import 'dart:async';

import 'package:lanjut_baca/models/app_notification.dart';
import 'package:lanjut_baca/models/book.dart';
import 'package:lanjut_baca/models/book_recommendation.dart';
import 'package:lanjut_baca/models/reading_entry.dart';
import 'package:lanjut_baca/models/shared_review.dart';
import 'package:lanjut_baca/services/auth_service.dart';
import 'package:lanjut_baca/services/book_api_service.dart';
import 'package:lanjut_baca/services/fcm_service.dart';
import 'package:lanjut_baca/services/firestore_reading_service.dart';
import 'package:lanjut_baca/storage/local_database.dart';
import 'package:lanjut_baca/storage/preferences_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class FakeAuthService implements AuthService {
  FakeAuthService({AuthUser? initialUser}) : _currentUser = initialUser;

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  @override
  Stream<AuthUser?> authStateChanges() => _controller.stream;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(
      uid: 'uid_test_1',
      email: email.trim(),
      displayName: 'Rizki Pratama',
    );
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final user = AuthUser(
      uid: 'uid_test_new',
      email: email.trim(),
      displayName: displayName?.trim(),
    );
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }
}

class FakeBookApiClient implements BookApiClient {
  FakeBookApiClient({
    this.booksToReturn = const <Book>[],
    this.errorToThrow,
    this.shareDelay = Duration.zero,
  });

  List<Book> booksToReturn;
  Object? errorToThrow;
  Duration shareDelay;
  final List<String> searchedQueries = <String>[];
  final List<SharedReviewRequest> sharedReviews = <SharedReviewRequest>[];
  final List<BookRecommendation> submitted = <BookRecommendation>[];

  @override
  Future<List<Book>> searchBooks(String query, {int page = 1}) async {
    final res = await searchBooksPage(query, page: page);
    return res.books;
  }

  @override
  Future<BookSearchPage> searchBooksPage(String query, {int page = 1}) async {
    searchedQueries.add(query);
    if (errorToThrow != null) throw errorToThrow!;
    final matched = booksToReturn
        .where(
          (b) =>
              query.trim().isEmpty ||
              b.title.toLowerCase().contains(query.toLowerCase()) ||
              b.author.toLowerCase().contains(query.toLowerCase()) ||
              booksToReturn.length <= 3,
        )
        .toList();
    return BookSearchPage(
      books: matched,
      numFound: matched.length,
      page: page,
    );
  }

  @override
  Future<SharedReviewResponse> shareReview(SharedReviewRequest request) async {
    if (shareDelay > Duration.zero) {
      await Future<void>.delayed(shareDelay);
    }
    if (errorToThrow != null) throw errorToThrow!;
    sharedReviews.add(request);
    return SharedReviewResponse(
      id: 101 + sharedReviews.length,
      bookKey: request.bookKey,
      title: request.title,
      sentAt: DateTime.now(),
    );
  }

  @override
  Future<BookRecommendation> submitRecommendation(
    BookRecommendation recommendation,
  ) async {
    if (errorToThrow != null) throw errorToThrow!;
    final created = BookRecommendation(
      id: 101 + submitted.length,
      title: recommendation.title,
      author: recommendation.author,
      course: recommendation.course,
      reason: recommendation.reason,
      submittedAt: recommendation.submittedAt ?? DateTime.now(),
    );
    submitted.add(created);
    return created;
  }
}

class FakePreferencesStorage implements PreferencesStorage {
  List<String> history = <String>[];
  bool gridView = false;
  String defaultFilter = 'reading';
  String themePref = 'terang';
  String textSizePref = 'sedang';
  bool saveHistory = true;
  bool readingReminder = true;
  bool notifOnboardingSeen = true;
  List<String> savedEmails = <String>[];

  @override
  Future<void> addSearchQuery(String query) async {
    final cleaned = query.trim();
    if (cleaned.isEmpty) return;
    history = [
      cleaned,
      ...history.where((q) => q.toLowerCase() != cleaned.toLowerCase()),
    ].take(18).toList();
  }

  @override
  Future<void> clearSearchHistory() async {
    history = <String>[];
  }

  @override
  Future<String> getDefaultStatusFilter() async => defaultFilter;

  @override
  Future<bool> getIsGridView() async => gridView;

  @override
  Future<List<String>> getSearchHistory() async => List.of(history);

  @override
  Future<void> setDefaultStatusFilter(String statusValue) async {
    defaultFilter = statusValue;
  }

  @override
  Future<void> setIsGridView(bool value) async {
    gridView = value;
  }

  @override
  Future<String> getThemePreference() async => themePref;

  @override
  Future<void> setThemePreference(String value) async {
    themePref = value;
  }

  @override
  Future<String> getTextSizePreference() async => textSizePref;

  @override
  Future<void> setTextSizePreference(String value) async {
    textSizePref = value;
  }

  @override
  Future<bool> getSaveSearchHistory() async => saveHistory;

  @override
  Future<void> setSaveSearchHistory(bool value) async {
    saveHistory = value;
  }

  @override
  Future<bool> getReadingReminderEnabled() async => readingReminder;

  @override
  Future<void> setReadingReminderEnabled(bool value) async {
    readingReminder = value;
  }

  @override
  Future<bool> getNotificationOnboardingSeen() async => notifOnboardingSeen;

  @override
  Future<void> setNotificationOnboardingSeen(bool value) async {
    notifOnboardingSeen = value;
  }

  @override
  Future<List<String>> getSavedEmails() async => List.of(savedEmails);

  @override
  Future<void> addSavedEmail(String email) async {
    final cleaned = email.trim();
    if (cleaned.isEmpty || !cleaned.contains('@')) return;
    savedEmails = [
      cleaned,
      ...savedEmails.where((e) => e.toLowerCase() != cleaned.toLowerCase()),
    ].take(5).toList();
  }

  @override
  Future<void> removeSavedEmail(String email) async {
    savedEmails = savedEmails
        .where((e) => e.toLowerCase() != email.trim().toLowerCase())
        .toList();
  }
}

class FakeLocalBookDatabase implements LocalBookDatabase {
  final Map<String, ({List<Book> books, DateTime cachedAt})> cachedByQuery =
      <String, ({List<Book> books, DateTime cachedAt})>{};
  final Map<String, ReadingEntry> readingEntries = <String, ReadingEntry>{};

  @override
  Future<void> cacheSearchResults(
    String query,
    List<Book> books, {
    DateTime? cachedAt,
  }) async {
    cachedByQuery[query.trim().toLowerCase()] = (
      books: List.of(books),
      cachedAt: cachedAt ?? DateTime.now(),
    );
  }

  @override
  Future<CachedSearchBundle> getCachedSearchBundle(String query) async {
    final hit = cachedByQuery[query.trim().toLowerCase()];
    if (hit == null) return const CachedSearchBundle(books: <Book>[]);
    return CachedSearchBundle(books: List.of(hit.books), cachedAt: hit.cachedAt);
  }

  @override
  Future<int> pruneOldCache({
    Duration maxAge = const Duration(days: 7),
  }) async {
    final cutoff = DateTime.now().subtract(maxAge);
    final keysToRemove = cachedByQuery.entries
        .where((e) => e.value.cachedAt.isBefore(cutoff))
        .map((e) => e.key)
        .toList();
    for (final k in keysToRemove) {
      cachedByQuery.remove(k);
    }
    return keysToRemove.length;
  }

  @override
  Future<CacheStats> getCacheStats() async {
    final count = cachedByQuery.values.fold<int>(
      0,
      (sum, entry) => sum + entry.books.length,
    );
    return CacheStats(
      entryCount: count,
      estimatedSizeMb: (count * 0.065).clamp(0.0, 40.0),
    );
  }

  @override
  Future<void> clearCachedBooks() async {
    cachedByQuery.clear();
  }

  @override
  Future<void> deleteReadingEntry(String bookId) async {
    readingEntries.remove(bookId);
  }

  @override
  Future<void> clearReadingEntries() async {
    readingEntries.clear();
  }

  @override
  Future<List<ReadingEntry>> getAllReadingEntries() async {
    final list = readingEntries.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<List<Book>> getCachedBooks({String? query}) async {
    if (query != null && query.trim().isNotEmpty) {
      final hit = cachedByQuery[query.trim().toLowerCase()];
      if (hit != null) return List.of(hit.books);
    }
    return cachedByQuery.values.expand((e) => e.books).toList();
  }

  @override
  Future<ReadingEntry?> getReadingEntryById(String bookId) async =>
      readingEntries[bookId];

  @override
  Future<List<ReadingEntry>> getUnsyncedEntries() async =>
      readingEntries.values.where((e) => !e.isSynced).toList();

  @override
  Future<void> markSynced(String bookId) async {
    final existing = readingEntries[bookId];
    if (existing != null) {
      readingEntries[bookId] = existing.copyWith(isSynced: true);
    }
  }

  @override
  Future<void> upsertReadingEntry(ReadingEntry entry) async {
    readingEntries[entry.bookId] = entry;
  }
}

class FakeReadingRemoteService implements ReadingRemoteService {
  FakeReadingRemoteService({this.failRemote = false});

  bool failRemote;
  final Map<String, Map<String, ReadingEntry>> _store =
      <String, Map<String, ReadingEntry>>{};
  final _controllers = <String, StreamController<List<ReadingEntry>>>{};
  final Map<String, List<AppNotification>> _notifs =
      <String, List<AppNotification>>{};
  final _notifControllers = <String, StreamController<List<AppNotification>>>{};
  final Map<String, Map<String, dynamic>> profiles =
      <String, Map<String, dynamic>>{};

  void _emit(String uid) {
    final controller = _controllers[uid];
    if (controller != null && !controller.isClosed) {
      controller.add((_store[uid]?.values ?? const <ReadingEntry>[]).toList());
    }
  }

  void _emitNotifs(String uid) {
    final controller = _notifControllers[uid];
    if (controller != null && !controller.isClosed) {
      controller.add(List.of(_notifs[uid] ?? const <AppNotification>[]));
    }
  }

  @override
  Future<void> deleteEntry(String uid, String bookId) async {
    if (failRemote) throw Exception('Offline');
    _store[uid]?.remove(bookId);
    _emit(uid);
  }

  @override
  Future<List<ReadingEntry>> fetchAllEntries(String uid) async {
    if (failRemote) throw Exception('Offline');
    return (_store[uid]?.values ?? const <ReadingEntry>[]).toList();
  }

  @override
  Future<void> saveUserProfile({
    required String uid,
    required String email,
    String? displayName,
    String? fcmToken,
    bool? readingReminderEnabled,
  }) async {
    if (failRemote) throw Exception('Offline');
    profiles[uid] = {
      'email': email,
      'displayName': displayName,
      'fcmToken': fcmToken,
      'readingReminderEnabled': readingReminderEnabled,
    };
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String uid) {
    final controller = _notifControllers.putIfAbsent(
      uid,
      () => StreamController<List<AppNotification>>.broadcast(),
    );
    return controller.stream;
  }

  @override
  Future<void> saveNotification(
    String uid,
    AppNotification notification,
  ) async {
    if (failRemote) throw Exception('Offline');
    final list = _notifs.putIfAbsent(uid, () => <AppNotification>[]);
    list.removeWhere((n) => n.id == notification.id);
    list.insert(0, notification);
    _emitNotifs(uid);
  }

  @override
  Future<void> markAllNotificationsRead(String uid) async {
    if (failRemote) throw Exception('Offline');
    final list = _notifs[uid];
    if (list == null) return;
    _notifs[uid] = list.map((n) => n.copyWith(isRead: true)).toList();
    _emitNotifs(uid);
  }

  @override
  Future<void> upsertEntry(String uid, ReadingEntry entry) async {
    if (failRemote) throw Exception('Offline');
    _store.putIfAbsent(uid, () => <String, ReadingEntry>{})[entry.bookId] =
        entry;
    _emit(uid);
  }

  @override
  Stream<List<ReadingEntry>> watchReadingList(String uid) {
    final controller = _controllers.putIfAbsent(
      uid,
      () => StreamController<List<ReadingEntry>>.broadcast(),
    );
    return controller.stream;
  }
}

class FakeNotificationService implements NotificationService {
  FakeNotificationService({this.fakeToken = 'fake_fcm_token_123'});

  final String? fakeToken;

  @override
  Future<AuthorizationStatus> getPermissionStatus() async =>
      AuthorizationStatus.authorized;

  @override
  Future<String?> getToken() async => fakeToken;

  @override
  Future<String?> initialize({
    required void Function(NotificationPayload payload) onMessageReceived,
    required void Function(String token) onTokenRefreshed,
  }) async =>
      fakeToken;

  @override
  Future<void> showLocalNotification({
    required String title,
    required String body,
    int? id,
  }) async {}
}

const sampleBooks = <Book>[
  Book(
    key: '/works/OL100W',
    title: 'Clean Architecture',
    author: 'Robert C. Martin',
    firstPublishYear: 2017,
    isbn: '9780134494166',
    pageCount: 432,
    publisher: 'Prentice Hall',
    subjects: ['Arsitektur', 'Rekayasa perangkat lunak'],
  ),
  Book(
    key: '/works/OL200W',
    title: 'Introduction to Algorithms',
    author: 'Thomas H. Cormen',
    firstPublishYear: 2009,
    isbn: '9780262033848',
    pageCount: 1312,
    publisher: 'MIT Press',
    subjects: ['Algoritma', 'Struktur data', 'Pemrograman'],
  ),
  Book(
    key: '/works/OL300W',
    title: 'Database System Concepts',
    author: 'Abraham Silberschatz',
    firstPublishYear: 2019,
    isbn: '9780078022159',
    pageCount: 1344,
    publisher: 'McGraw-Hill',
    subjects: ['Basis data', 'SQL'],
  ),
];
