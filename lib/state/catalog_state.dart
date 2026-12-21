// ignore_for_file: prefer_initializing_formals
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../models/book_recommendation.dart';
import '../services/book_api_service.dart';
import '../storage/local_database.dart';
import '../storage/preferences_storage.dart';

enum SearchViewStatus {
  idle,
  loading,
  loaded,
  empty,
  offline,
  timeout,
  error,
}

class CatalogSearchResult {
  const CatalogSearchResult({
    required this.books,
    required this.fromCache,
    this.warningMessage,
    this.cachedAt,
    this.numFound = 0,
  });

  final List<Book> books;
  final bool fromCache;
  final String? warningMessage;
  final DateTime? cachedAt;
  final int numFound;
}

class CatalogState extends ChangeNotifier {
  CatalogState({
    required BookApiClient apiService,
    required LocalBookDatabase localDatabase,
    required PreferencesStorage preferencesStorage,
  })  : _apiService = apiService,
        _localDatabase = localDatabase,
        _preferencesStorage = preferencesStorage;

  final BookApiClient _apiService;
  final LocalBookDatabase _localDatabase;
  final PreferencesStorage _preferencesStorage;

  static const String initialQuery = 'algoritma';
  static const Duration cacheFreshness = Duration(minutes: 15);
  static const Duration debounceDuration = Duration(milliseconds: 400);

  String _currentQuery = initialQuery;
  List<String> _searchHistory = const <String>[];
  bool _isGridView = false;
  bool _saveHistory = true;
  bool _initialized = false;

  SearchViewStatus _status = SearchViewStatus.idle;
  List<Book> _results = const <Book>[];
  int _totalFound = 0;
  int _currentPage = 1;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  bool _fromCache = false;
  DateTime? _cacheTimestamp;
  String? _errorMessage;
  CacheStats _cacheStats = const CacheStats(entryCount: 0, estimatedSizeMb: 0);

  Future<CatalogSearchResult>? _searchFuture;
  Timer? _debounceTimer;
  int _searchRequestSeq = 0;

  bool _isSubmittingRecommendation = false;
  String? _recommendationError;
  final List<BookRecommendation> _submittedRecommendations =
      <BookRecommendation>[];

  String get currentQuery => _currentQuery;
  List<String> get searchHistory => List.unmodifiable(_searchHistory);
  bool get isGridView => _isGridView;
  bool get initialized => _initialized;
  SearchViewStatus get status => _status;
  List<Book> get results => List.unmodifiable(_results);
  int get totalFound => _totalFound;
  int get currentPage => _currentPage;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  bool get fromCache => _fromCache;
  DateTime? get cacheTimestamp => _cacheTimestamp;
  String? get errorMessage => _errorMessage;
  CacheStats get cacheStats => _cacheStats;
  Future<CatalogSearchResult>? get searchFuture => _searchFuture;

  bool get isSubmittingRecommendation => _isSubmittingRecommendation;
  String? get recommendationError => _recommendationError;
  List<BookRecommendation> get submittedRecommendations =>
      List.unmodifiable(_submittedRecommendations);

  Future<void> initialize() async {
    if (_initialized) return;
    await _localDatabase.pruneOldCache();
    _searchHistory = await _preferencesStorage.getSearchHistory();
    _isGridView = await _preferencesStorage.getIsGridView();
    _saveHistory = await _preferencesStorage.getSaveSearchHistory();
    _cacheStats = await _localDatabase.getCacheStats();
    if (_searchHistory.isNotEmpty) {
      _currentQuery = _searchHistory.first;
    }
    _initialized = true;
    final initialFuture = _executeSearch(
      _currentQuery,
      recordHistory: false,
      allowFreshCache: true,
    );
    // Prevent unhandled zone error when startup search fails before SearchResultsPage attaches FutureBuilder.
    _logIfFailed(initialFuture);
    _searchFuture = initialFuture;
    notifyListeners();
  }

  void syncSaveHistoryPreference(bool enabled) {
    _saveHistory = enabled;
  }

  /// Debounced search triggered while typing (400 ms per spec Page 20).
  void onQueryChanged(String query) {
    _debounceTimer?.cancel();
    final cleaned = query.trim();
    if (cleaned.isEmpty) return;
    _debounceTimer = Timer(debounceDuration, () {
      search(cleaned);
    });
  }

  void search(String query, {bool forceRefresh = false}) {
    _debounceTimer?.cancel();
    final cleaned = query.trim();
    if (cleaned.isEmpty) return;
    _currentQuery = cleaned;
    _currentPage = 1;
    final future = _executeSearch(
      cleaned,
      recordHistory: true,
      allowFreshCache: !forceRefresh,
    );
    _logIfFailed(future);
    _searchFuture = future;
    notifyListeners();
  }

  void retrySearch() {
    search(_currentQuery, forceRefresh: true);
  }

  /// Mencetak galat pencarian ke konsol, lalu menandainya sudah ditangani
  /// supaya tidak muncul sebagai unhandled zone error.
  void _logIfFailed(Future<CatalogSearchResult> future) {
    future.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        debugPrint('CatalogState: pencarian gagal — $error');
      },
    );
    future.ignore();
  }

  Future<CatalogSearchResult> _executeSearch(
    String query, {
    required bool recordHistory,
    required bool allowFreshCache,
  }) async {
    final requestId = ++_searchRequestSeq;
    _status = SearchViewStatus.loading;
    _errorMessage = null;
    _fromCache = false;
    _hasMore = false;
    notifyListeners();

    try {
      if (recordHistory && _saveHistory) {
        await _preferencesStorage.addSearchQuery(query);
        if (requestId == _searchRequestSeq) {
          _searchHistory = await _preferencesStorage.getSearchHistory();
          notifyListeners();
        }
      }

      // 15-minute cache check for identical query (Page 20)
      if (allowFreshCache) {
        final cached = await _localDatabase.getCachedSearchBundle(query);
        if (cached.books.isNotEmpty && cached.cachedAt != null) {
          final age = DateTime.now().difference(cached.cachedAt!);
          if (age <= cacheFreshness) {
            if (requestId == _searchRequestSeq) {
              _results = cached.books;
              _totalFound = cached.books.length;
              _fromCache = true;
              _cacheTimestamp = cached.cachedAt;
              _status = SearchViewStatus.loaded;
              _hasMore = cached.books.length >= 20;
              notifyListeners();
            }
            return CatalogSearchResult(
              books: cached.books,
              fromCache: true,
              cachedAt: cached.cachedAt,
              numFound: cached.books.length,
            );
          }
        }
      }

      try {
        final pageResult = await _apiService.searchBooksPage(query, page: 1);
        final remoteBooks = pageResult.books;
        final now = DateTime.now();

        if (remoteBooks.isNotEmpty) {
          try {
            await _localDatabase.cacheSearchResults(
              query,
              remoteBooks,
              cachedAt: now,
            );
            _cacheStats = await _localDatabase.getCacheStats();
          } catch (cacheError) {
            debugPrint('CatalogState: gagal menyimpan cache SQLite — $cacheError');
          }
        }

        final resolvedTotal = pageResult.numFound > 0
            ? pageResult.numFound
            : remoteBooks.length;

        if (requestId == _searchRequestSeq) {
          _results = remoteBooks;
          _totalFound = resolvedTotal;
          _currentPage = 1;
          _fromCache = false;
          _cacheTimestamp = now;
          _hasMore = remoteBooks.length >= 20 && _results.length < _totalFound;
          _status = remoteBooks.isEmpty
              ? SearchViewStatus.empty
              : SearchViewStatus.loaded;
          notifyListeners();
        }

        return CatalogSearchResult(
          books: remoteBooks,
          fromCache: false,
          cachedAt: now,
          numFound: resolvedTotal,
        );
      } on BookApiException catch (e) {
        List<Book> fallback = const <Book>[];
        DateTime? ts;
        try {
          final exactCached = await _localDatabase.getCachedSearchBundle(query);
          fallback = exactCached.books;
          ts = exactCached.cachedAt;

          if (fallback.isEmpty) {
            fallback = await _localDatabase.getCachedBooks(query: query);
          }
          if (fallback.isEmpty) {
            fallback = await _localDatabase.getCachedBooks();
          }
        } catch (cacheError) {
          debugPrint('CatalogState: gagal membaca cache SQLite — $cacheError');
        }

        if (requestId == _searchRequestSeq) {
          _errorMessage = e.message;
          _results = fallback;
          _totalFound = fallback.length;
          _fromCache = fallback.isNotEmpty;
          _cacheTimestamp = ts;
          _hasMore = false;
          _status = e.isTimeout
              ? SearchViewStatus.timeout
              : (e.isOffline ? SearchViewStatus.offline : SearchViewStatus.error);
          notifyListeners();
        }

        if (fallback.isNotEmpty) {
          return CatalogSearchResult(
            books: fallback,
            fromCache: true,
            warningMessage: e.message,
            cachedAt: ts,
            numFound: fallback.length,
          );
        }
        rethrow;
      }
    } on BookApiException {
      // Sudah ditangani di blok dalam; status dan pesan sudah terisi.
      rethrow;
    } catch (error, stack) {
      // Jaring pengaman: galat SQLite, shared_preferences, parsing, atau
      // plugin native yang belum dimuat. Tanpa blok ini status tersangkut
      // di loading dan spinner berputar selamanya.
      debugPrint('CatalogState._executeSearch gagal: $error');
      debugPrintStack(stackTrace: stack, label: 'CatalogState');
      if (requestId == _searchRequestSeq) {
        _errorMessage = 'Terjadi galat tak terduga: $error';
        _results = const <Book>[];
        _totalFound = 0;
        _fromCache = false;
        _hasMore = false;
        _status = SearchViewStatus.error;
        notifyListeners();
      }
      rethrow;
    } finally {
      // Apa pun yang terjadi, status tidak boleh berhenti di loading.
      if (requestId == _searchRequestSeq && _status == SearchViewStatus.loading) {
        _status = SearchViewStatus.error;
        _errorMessage ??= 'Pencarian berhenti tanpa hasil.';
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore || _status != SearchViewStatus.loaded) {
      return;
    }
    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = _currentPage + 1;
      final pageResult = await _apiService.searchBooksPage(
        _currentQuery,
        page: nextPage,
      );
      if (pageResult.books.isEmpty) {
        _hasMore = false;
      } else {
        final existingIds = _results.map((b) => b.docId).toSet();
        final merged = [
          ..._results,
          ...pageResult.books.where((b) => !existingIds.contains(b.docId)),
        ];
        _results = merged;
        _currentPage = nextPage;
        _hasMore = pageResult.books.length >= 20 &&
            (_totalFound == 0 || _results.length < _totalFound);
      }
    } catch (_) {
      _hasMore = false;
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> refreshCacheStats() async {
    _cacheStats = await _localDatabase.getCacheStats();
    notifyListeners();
  }

  Future<void> clearCache() async {
    await _localDatabase.clearCachedBooks();
    _cacheStats = await _localDatabase.getCacheStats();
    notifyListeners();
  }

  Future<void> toggleViewMode() async {
    _isGridView = !_isGridView;
    await _preferencesStorage.setIsGridView(_isGridView);
    notifyListeners();
  }

  Future<void> setGridView(bool value) async {
    if (_isGridView == value) return;
    _isGridView = value;
    await _preferencesStorage.setIsGridView(value);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await _preferencesStorage.clearSearchHistory();
    _searchHistory = const <String>[];
    notifyListeners();
  }

  Future<BookRecommendation?> submitRecommendation({
    required String title,
    required String author,
    required String course,
    required String reason,
  }) async {
    _isSubmittingRecommendation = true;
    _recommendationError = null;
    notifyListeners();

    try {
      final payload = BookRecommendation(
        title: title,
        author: author,
        course: course,
        reason: reason,
        submittedAt: DateTime.now(),
      );
      final created = await _apiService.submitRecommendation(payload);
      _submittedRecommendations.insert(0, created);
      return created;
    } on BookApiException catch (e) {
      _recommendationError = e.message;
      return null;
    } catch (e) {
      _recommendationError = 'Gagal mengirim usulan: $e';
      return null;
    } finally {
      _isSubmittingRecommendation = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
