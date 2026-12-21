import 'package:lanjut_baca/models/reading_entry.dart';
import 'package:lanjut_baca/services/book_api_service.dart';
import 'package:lanjut_baca/state/catalog_state.dart';
import 'package:lanjut_baca/state/reading_list_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  group('CatalogState & 7-day cache pruning', () {
    test('prunes cache entries older than 7 days on initialize', () async {
      final db = FakeLocalBookDatabase();
      await db.cacheSearchResults(
        'old_query',
        sampleBooks,
        cachedAt: DateTime.now().subtract(const Duration(days: 9)),
      );
      await db.cacheSearchResults(
        'fresh_query',
        sampleBooks,
        cachedAt: DateTime.now().subtract(const Duration(days: 2)),
      );

      final removed = await db.pruneOldCache();
      expect(removed, 1);
      expect(await db.getCachedSearchBundle('old_query'),
          predicate((dynamic b) => (b.books as List).isEmpty));
      expect((await db.getCachedSearchBundle('fresh_query')).books, isNotEmpty);
    });

    test('caches search results and falls back to cache when offline',
        () async {
      final api = FakeBookApiClient(booksToReturn: sampleBooks);
      final db = FakeLocalBookDatabase();
      final prefs = FakePreferencesStorage();

      final state = CatalogState(
        apiService: api,
        localDatabase: db,
        preferencesStorage: prefs,
      );

      await state.initialize();
      final onlineResult = await state.searchFuture!;
      expect(onlineResult.fromCache, isFalse);
      expect(onlineResult.books, hasLength(3));

      // Simulate offline error on a new query
      api.errorToThrow = const BookApiException(
        'Tidak ada koneksi internet.',
        isOffline: true,
      );
      state.search('Clean Architecture', forceRefresh: true);
      final offlineResult = await state.searchFuture!;
      expect(offlineResult.fromCache, isTrue);
      expect(offlineResult.books, isNotEmpty);
      expect(state.status, SearchViewStatus.offline);
      expect(state.searchHistory, contains('Clean Architecture'));
    });
  });

  group('ReadingListState', () {
    test('saves offline-first and syncs pending entries when online', () async {
      final db = FakeLocalBookDatabase();
      final remote = FakeReadingRemoteService(failRemote: true);
      final prefs = FakePreferencesStorage();

      final state = ReadingListState(
        localDatabase: db,
        remoteService: remote,
        preferencesStorage: prefs,
      );

      await state.initialize();
      await state.bindUser('uid_1');

      await state.saveBook(
        book: sampleBooks.first,
        status: ReadingStatus.reading,
        review: 'Sedang baca bab 3.',
        rating: 4,
      );

      expect(state.allEntries, hasLength(1));
      expect(state.unsyncedCount, 1);
      expect(state.reviewedEntries, hasLength(1));

      // Reconnect and sync
      remote.failRemote = false;
      final synced = await state.syncPending();
      expect(synced, 1);
      expect(state.unsyncedCount, 0);
    });

    test('moves book between shelves (updateStatus) and tracks monthly stats',
        () async {
      final db = FakeLocalBookDatabase();
      final remote = FakeReadingRemoteService();
      final prefs = FakePreferencesStorage();

      final state = ReadingListState(
        localDatabase: db,
        remoteService: remote,
        preferencesStorage: prefs,
      );
      await state.initialize();
      await state.bindUser('uid_1');

      await state.saveBook(
        book: sampleBooks[0],
        status: ReadingStatus.wantToRead,
      );
      await state.saveBook(
        book: sampleBooks[1],
        status: ReadingStatus.finished,
      );

      await state.setShelf(ReadingStatus.finished);
      expect(state.filteredEntries, hasLength(1));
      expect(state.filteredEntries.first.title, 'Introduction to Algorithms');

      await state.updateStatus(sampleBooks[0].docId, ReadingStatus.finished);
      expect(state.filteredEntries, hasLength(2));

      final monthly = state.finishedCountsByMonth(DateTime.now().year);
      expect(monthly[DateTime.now().month - 1], 2);
    });
  });
}
