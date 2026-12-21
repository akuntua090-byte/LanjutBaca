// ignore_for_file: prefer_initializing_formals
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../models/reading_entry.dart';
import '../models/shared_review.dart';
import '../services/book_api_service.dart';
import '../services/firestore_reading_service.dart';
import '../storage/local_database.dart';
import '../storage/preferences_storage.dart';

enum ShelfSortMode {
  recent('Terbaru diubah'),
  titleAsc('Judul A–Z'),
  progressDesc('Kemajuan terbanyak');

  const ShelfSortMode(this.label);
  final String label;
}

class ReadingListState extends ChangeNotifier {
  ReadingListState({
    required LocalBookDatabase localDatabase,
    required ReadingRemoteService remoteService,
    required PreferencesStorage preferencesStorage,
    BookApiClient? apiService,
  })  : _localDatabase = localDatabase,
        _remoteService = remoteService,
        _preferencesStorage = preferencesStorage,
        _apiService = apiService;

  final LocalBookDatabase _localDatabase;
  final ReadingRemoteService _remoteService;
  final PreferencesStorage _preferencesStorage;
  final BookApiClient? _apiService;

  List<ReadingEntry> _entries = const <ReadingEntry>[];
  String _activeFilter = ReadingStatus.reading.value;
  ShelfSortMode _sortMode = ShelfSortMode.recent;
  bool _isSyncing = false;
  bool _isSharingReview = false;
  String? _shareReviewError;
  String? _syncStatusMessage;
  String? _activeUid;
  Stream<List<ReadingEntry>>? _cachedRemoteStream;
  StreamSubscription<List<ReadingEntry>>? _remoteSub;

  List<ReadingEntry> get allEntries => List.unmodifiable(_entries);
  String get activeFilter => _activeFilter;
  ReadingStatus get activeShelf => ReadingStatus.fromValue(_activeFilter);
  ShelfSortMode get sortMode => _sortMode;
  bool get isSyncing => _isSyncing;
  bool get isSharingReview => _isSharingReview;
  String? get shareReviewError => _shareReviewError;
  String? get syncStatusMessage => _syncStatusMessage;

  int get unsyncedCount => _entries.where((e) => !e.isSynced).length;

  int countByStatus(ReadingStatus status) =>
      _entries.where((e) => e.status == status).length;

  List<ReadingEntry> entriesForStatus(ReadingStatus status) {
    final filtered = _entries.where((e) => e.status == status).toList();
    return _applySort(filtered);
  }

  List<ReadingEntry> get currentlyReading =>
      entriesForStatus(ReadingStatus.reading);

  List<ReadingEntry> get filteredEntries {
    final base = _activeFilter == 'all'
        ? List<ReadingEntry>.from(_entries)
        : _entries.where((e) => e.status.value == _activeFilter).toList();
    return _applySort(base);
  }

  List<ReadingEntry> _applySort(List<ReadingEntry> list) {
    switch (_sortMode) {
      case ShelfSortMode.recent:
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      case ShelfSortMode.titleAsc:
        list.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case ShelfSortMode.progressDesc:
        list.sort((a, b) => b.progressRatio.compareTo(a.progressRatio));
    }
    return List.unmodifiable(list);
  }

  List<ReadingEntry> get reviewedEntries =>
      _entries.where((e) => e.hasReview).toList(growable: false);

  /// Books in "Sedang dibaca" not opened for at least [threshold] (7 days per spec).
  List<ReadingEntry> staleReadingBooks({
    Duration threshold = const Duration(days: 7),
  }) {
    final cutoff = DateTime.now().subtract(threshold);
    return _entries.where((e) {
      if (e.status != ReadingStatus.reading) return false;
      final lastOpened = e.lastOpenedAt ?? e.updatedAt;
      return lastOpened.isBefore(cutoff);
    }).toList(growable: false);
  }

  /// Monthly finished book counts (index 0 = Jan ... 11 = Dec) for [year].
  List<int> finishedCountsByMonth(int year) {
    final counts = List<int>.filled(12, 0);
    for (final entry in _entries) {
      if (entry.status == ReadingStatus.finished &&
          entry.updatedAt.year == year) {
        counts[entry.updatedAt.month - 1]++;
      }
    }
    return counts;
  }

  ReadingEntry? findByBookId(String bookId) {
    for (final entry in _entries) {
      if (entry.bookId == bookId) return entry;
    }
    return null;
  }

  Stream<List<ReadingEntry>>? watchRemoteStream() => _cachedRemoteStream;

  Future<void> initialize() async {
    final savedFilter = await _preferencesStorage.getDefaultStatusFilter();
    _activeFilter = savedFilter == 'all'
        ? ReadingStatus.reading.value
        : ReadingStatus.fromValue(savedFilter).value;
    _entries = await _localDatabase.getAllReadingEntries();
    notifyListeners();
  }

  Future<void> bindUser(String? uid) async {
    if (_activeUid == uid) return;
    final previousUid = _activeUid;
    _activeUid = uid;
    await _remoteSub?.cancel();
    _remoteSub = null;
    _cachedRemoteStream = null;

    // Prevent leaking previous user's local SQLite shelf into another account on sign-out/switch.
    if (previousUid != null && previousUid.isNotEmpty) {
      await _localDatabase.clearReadingEntries();
      _entries = const <ReadingEntry>[];
      notifyListeners();
    }

    if (uid == null || uid.isEmpty) {
      _entries = await _localDatabase.getAllReadingEntries();
      notifyListeners();
      return;
    }

    final stream = _remoteService.watchReadingList(uid).asBroadcastStream();
    _cachedRemoteStream = stream;

    _remoteSub = stream.listen(
      (remoteEntries) async {
        for (final entry in remoteEntries) {
          final local = await _localDatabase.getReadingEntryById(entry.bookId);
          if (local == null ||
              local.isSynced ||
              entry.updatedAt.isAfter(local.updatedAt)) {
            await _localDatabase.upsertReadingEntry(
              entry.copyWith(
                isSynced: true,
                pageCount: entry.pageCount ?? local?.pageCount,
                lastPage: entry.lastPage > 0
                    ? entry.lastPage
                    : (local?.lastPage ?? 0),
                lastOpenedAt: entry.lastOpenedAt ?? local?.lastOpenedAt,
                isShared: entry.isShared || (local?.isShared ?? false),
              ),
            );
          }
        }
        _entries = await _localDatabase.getAllReadingEntries();
        notifyListeners();
      },
      onError: (Object error) {
        _syncStatusMessage = _describeFirestoreError(error);
        debugPrint('ReadingListState stream error: $error');
        notifyListeners();
      },
    );

    await syncPending();
  }

  Future<void> setShelf(ReadingStatus shelf) async {
    await setFilter(shelf.value);
  }

  Future<void> setFilter(String filterValue) async {
    if (_activeFilter == filterValue) return;
    _activeFilter = filterValue;
    await _preferencesStorage.setDefaultStatusFilter(filterValue);
    notifyListeners();
  }

  void setSortMode(ShelfSortMode mode) {
    if (_sortMode == mode) return;
    _sortMode = mode;
    notifyListeners();
  }

  Future<void> saveBook({
    required Book book,
    required ReadingStatus status,
    String? review,
    int? rating,
    int? lastPage,
  }) async {
    final existing = findByBookId(book.docId);
    final totalPages = book.pageCount ?? existing?.pageCount;
    final resolvedLastPage = lastPage ??
        (status == ReadingStatus.finished && totalPages != null
            ? totalPages
            : existing?.lastPage ?? 0);

    final entry = ReadingEntry(
      bookId: book.docId,
      title: book.title,
      author: book.author,
      firstPublishYear: book.firstPublishYear ?? existing?.firstPublishYear,
      coverUrl: book.coverUrl ?? existing?.coverUrl,
      status: status,
      review: review ?? existing?.review ?? '',
      rating: rating ?? existing?.rating ?? 0,
      updatedAt: DateTime.now(),
      isSynced: false,
      pageCount: totalPages,
      lastPage: resolvedLastPage,
      lastOpenedAt: DateTime.now(),
      isShared: existing?.isShared ?? false,
    );

    // Offline-first: write to SQLite immediately.
    await _localDatabase.upsertReadingEntry(entry);
    _entries = await _localDatabase.getAllReadingEntries();
    notifyListeners();

    await _pushSingleToRemote(entry);
  }

  Future<void> updateStatus(String bookId, ReadingStatus nextStatus) async {
    final existing = findByBookId(bookId);
    if (existing == null) return;
    final nextLastPage = nextStatus == ReadingStatus.finished
        ? existing.effectiveTotalPages
        : existing.lastPage;

    final updated = existing.copyWith(
      status: nextStatus,
      lastPage: nextLastPage,
      updatedAt: DateTime.now(),
      lastOpenedAt: DateTime.now(),
      isSynced: false,
    );
    await _localDatabase.upsertReadingEntry(updated);
    _entries = await _localDatabase.getAllReadingEntries();
    notifyListeners();

    await _pushSingleToRemote(updated);
  }

  Future<void> updateProgress(String bookId, int lastPage) async {
    final existing = findByBookId(bookId);
    if (existing == null) return;
    final clamped = lastPage.clamp(0, existing.effectiveTotalPages);
    final updated = existing.copyWith(
      lastPage: clamped,
      lastOpenedAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isSynced: false,
    );
    await _localDatabase.upsertReadingEntry(updated);
    _entries = await _localDatabase.getAllReadingEntries();
    notifyListeners();

    await _pushSingleToRemote(updated);
  }

  Future<void> markBookOpened(String bookId) async {
    final existing = findByBookId(bookId);
    if (existing == null) return;
    final updated = existing.copyWith(lastOpenedAt: DateTime.now());
    await _localDatabase.upsertReadingEntry(updated);
    _entries = await _localDatabase.getAllReadingEntries();
    notifyListeners();
  }

  Future<void> updateReview({
    required String bookId,
    required String review,
    required int rating,
    Book? fallbackBook,
  }) async {
    final existing = findByBookId(bookId);
    if (existing == null) {
      if (fallbackBook != null) {
        await saveBook(
          book: fallbackBook,
          status: ReadingStatus.wantToRead,
          review: review.trim(),
          rating: rating.clamp(0, 5),
        );
      }
      return;
    }

    final updated = existing.copyWith(
      review: review.trim(),
      rating: rating.clamp(0, 5),
      updatedAt: DateTime.now(),
      isSynced: false,
    );
    await _localDatabase.upsertReadingEntry(updated);
    _entries = await _localDatabase.getAllReadingEntries();
    notifyListeners();

    await _pushSingleToRemote(updated);
  }

  /// Sends personal review to campus catalog simulation API (POST).
  /// Never deletes or modifies local review on failure.
  Future<SharedReviewResponse?> shareReviewToCampus({
    required Book book,
    required int rating,
    required String notes,
    required String authorName,
  }) async {
    final api = _apiService;
    if (api == null) return null;

    _isSharingReview = true;
    _shareReviewError = null;
    notifyListeners();

    try {
      final response = await api.shareReview(
        SharedReviewRequest(
          bookKey: book.key,
          title: book.title,
          rating: rating,
          notes: notes,
          authorName: authorName,
        ),
      );

      final existing = findByBookId(book.docId);
      if (existing != null) {
        final marked = existing.copyWith(isShared: true);
        await _localDatabase.upsertReadingEntry(marked);
        _entries = await _localDatabase.getAllReadingEntries();
      }
      return response;
    } on BookApiException catch (e) {
      _shareReviewError = e.message;
      return null;
    } catch (e) {
      _shareReviewError = 'Gagal mengirim ulasan: $e';
      return null;
    } finally {
      _isSharingReview = false;
      notifyListeners();
    }
  }

  void clearShareError() {
    if (_shareReviewError == null) return;
    _shareReviewError = null;
    notifyListeners();
  }

  Future<void> removeBook(String bookId) async {
    await _localDatabase.deleteReadingEntry(bookId);
    _entries = await _localDatabase.getAllReadingEntries();
    notifyListeners();

    final uid = _activeUid;
    if (uid != null && uid.isNotEmpty) {
      try {
        await _remoteService.deleteEntry(uid, bookId);
      } catch (_) {
        _syncStatusMessage =
            'Dihapus lokal. Sinkronisasi cloud akan dicoba ulang saat online.';
        notifyListeners();
      }
    }
  }

  Future<void> _pushSingleToRemote(ReadingEntry entry) async {
    final uid = _activeUid;
    if (uid == null || uid.isEmpty) return;

    try {
      await _remoteService.upsertEntry(uid, entry.copyWith(isSynced: true));
      await _localDatabase.markSynced(entry.bookId);
      _entries = await _localDatabase.getAllReadingEntries();
      _syncStatusMessage = 'Tersinkron';
    } catch (error) {
      debugPrint('ReadingListState push error: $error');
      _syncStatusMessage = _describeFirestoreError(error);
    }
    notifyListeners();
  }

  Future<int> syncPending() async {
    final uid = _activeUid;
    if (uid == null || uid.isEmpty) return 0;

    _isSyncing = true;
    notifyListeners();

    int synced = 0;
    try {
      final pending = await _localDatabase.getUnsyncedEntries();
      for (final entry in pending) {
        await _remoteService.upsertEntry(uid, entry.copyWith(isSynced: true));
        await _localDatabase.markSynced(entry.bookId);
        synced++;
      }
      _entries = await _localDatabase.getAllReadingEntries();
      _syncStatusMessage = synced > 0
          ? '$synced perubahan berhasil disinkronkan.'
          : 'Tersinkron';
    } catch (error) {
      debugPrint('ReadingListState syncPending error: $error');
      _syncStatusMessage = _describeFirestoreError(error);
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
    return synced;
  }

  static String _describeFirestoreError(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Akses Firestore ditolak (periksa Security Rules).';
        case 'unauthenticated':
          return 'Sesi masuk berakhir. Silakan masuk kembali.';
        case 'unavailable':
        case 'network-request-failed':
          return 'Disimpan lokal (offline). Akan disinkronkan saat online.';
        case 'deadline-exceeded':
          return 'Sinkronisasi lambat. Disimpan lokal sementara.';
        default:
          return 'Sinkronisasi tertunda (${error.code}).';
      }
    }
    if (error is TimeoutException) {
      return 'Sinkronisasi habis waktu. Disimpan lokal sementara.';
    }
    return 'Disimpan lokal (offline). Akan disinkronkan saat online.';
  }

  @override
  void dispose() {
    _remoteSub?.cancel();
    super.dispose();
  }
}
