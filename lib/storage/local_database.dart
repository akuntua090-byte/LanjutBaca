import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../models/reading_entry.dart';

class CachedSearchBundle {
  const CachedSearchBundle({
    required this.books,
    this.cachedAt,
  });

  final List<Book> books;
  final DateTime? cachedAt;
}

class CacheStats {
  const CacheStats({
    required this.entryCount,
    required this.estimatedSizeMb,
  });

  final int entryCount;
  final double estimatedSizeMb;
}

abstract class LocalBookDatabase {
  Future<void> cacheSearchResults(
    String query,
    List<Book> books, {
    DateTime? cachedAt,
  });
  Future<List<Book>> getCachedBooks({String? query});
  Future<CachedSearchBundle> getCachedSearchBundle(String query);
  Future<int> pruneOldCache({Duration maxAge = const Duration(days: 7)});
  Future<CacheStats> getCacheStats();
  Future<void> clearCachedBooks();

  Future<List<ReadingEntry>> getAllReadingEntries();
  Future<ReadingEntry?> getReadingEntryById(String bookId);
  Future<void> upsertReadingEntry(ReadingEntry entry);
  Future<void> deleteReadingEntry(String bookId);
  Future<void> clearReadingEntries();
  Future<List<ReadingEntry>> getUnsyncedEntries();
  Future<void> markSynced(String bookId);
}

class SqfliteBookDatabase implements LocalBookDatabase {
  static const _dbName = 'lanjut_baca.db';
  static const _dbVersion = 2;
  static const _tableCachedBooks = 'cached_books';
  static const _tableReadingList = 'reading_list';

  Database? _database;

  Future<Database> get _db async {
    if (_database != null) return _database!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    _database = await openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableCachedBooks (
            book_key TEXT PRIMARY KEY,
            query TEXT NOT NULL,
            title TEXT NOT NULL,
            author TEXT NOT NULL,
            first_publish_year INTEGER,
            cover_id INTEGER,
            cover_url TEXT,
            isbn TEXT,
            page_count INTEGER,
            publisher TEXT,
            subjects TEXT,
            cached_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE $_tableReadingList (
            book_id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            author TEXT NOT NULL,
            first_publish_year INTEGER,
            cover_url TEXT,
            status TEXT NOT NULL,
            review TEXT NOT NULL,
            rating INTEGER NOT NULL DEFAULT 0,
            updated_at TEXT NOT NULL,
            is_synced INTEGER NOT NULL DEFAULT 0,
            page_count INTEGER,
            last_page INTEGER NOT NULL DEFAULT 0,
            last_opened_at TEXT,
            is_shared INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _safeAddColumn(db, _tableCachedBooks, 'page_count INTEGER');
          await _safeAddColumn(db, _tableCachedBooks, 'publisher TEXT');
          await _safeAddColumn(db, _tableCachedBooks, 'subjects TEXT');
          await _safeAddColumn(db, _tableReadingList, 'page_count INTEGER');
          await _safeAddColumn(
            db,
            _tableReadingList,
            'last_page INTEGER NOT NULL DEFAULT 0',
          );
          await _safeAddColumn(db, _tableReadingList, 'last_opened_at TEXT');
          await _safeAddColumn(
            db,
            _tableReadingList,
            'is_shared INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
    );
    return _database!;
  }

  Future<void> _safeAddColumn(
    Database db,
    String table,
    String columnDef,
  ) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $columnDef');
    } catch (_) {
      // Ignore if column already exists.
    }
  }

  @override
  Future<void> cacheSearchResults(
    String query,
    List<Book> books, {
    DateTime? cachedAt,
  }) async {
    final db = await _db;
    final normalized = query.trim().toLowerCase();
    final ts = cachedAt ?? DateTime.now();
    await db.transaction((txn) async {
      await txn.delete(
        _tableCachedBooks,
        where: 'query = ?',
        whereArgs: [normalized],
      );
      for (final book in books) {
        await txn.insert(
          _tableCachedBooks,
          book.toDbMap(normalized, cachedAt: ts),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<List<Book>> getCachedBooks({String? query}) async {
    final db = await _db;
    final rows = query != null && query.trim().isNotEmpty
        ? await db.query(
            _tableCachedBooks,
            where: 'query = ? OR LOWER(title) LIKE ? OR LOWER(author) LIKE ?',
            whereArgs: [
              query.trim().toLowerCase(),
              '%${query.trim().toLowerCase()}%',
              '%${query.trim().toLowerCase()}%',
            ],
            orderBy: 'cached_at DESC',
          )
        : await db.query(
            _tableCachedBooks,
            orderBy: 'cached_at DESC',
            limit: 25,
          );
    return rows.map(Book.fromDbMap).toList();
  }

  @override
  Future<CachedSearchBundle> getCachedSearchBundle(String query) async {
    final db = await _db;
    final normalized = query.trim().toLowerCase();
    final rows = await db.query(
      _tableCachedBooks,
      where: 'query = ?',
      whereArgs: [normalized],
      orderBy: 'cached_at DESC',
    );
    if (rows.isEmpty) {
      return const CachedSearchBundle(books: <Book>[]);
    }
    final ts = DateTime.tryParse(rows.first['cached_at'] as String? ?? '');
    return CachedSearchBundle(
      books: rows.map(Book.fromDbMap).toList(),
      cachedAt: ts,
    );
  }

  @override
  Future<int> pruneOldCache({
    Duration maxAge = const Duration(days: 7),
  }) async {
    final db = await _db;
    final cutoff = DateTime.now().subtract(maxAge).toIso8601String();
    return db.delete(
      _tableCachedBooks,
      where: 'cached_at < ?',
      whereArgs: [cutoff],
    );
  }

  @override
  Future<CacheStats> getCacheStats() async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM $_tableCachedBooks',
    );
    final count = Sqflite.firstIntValue(result) ?? 0;
    // Estimate ~65 KB per cached book + thumbnail metadata
    final mb = (count * 0.065).clamp(0.0, 40.0);
    return CacheStats(entryCount: count, estimatedSizeMb: mb);
  }

  @override
  Future<void> clearCachedBooks() async {
    final db = await _db;
    await db.delete(_tableCachedBooks);
  }

  @override
  Future<List<ReadingEntry>> getAllReadingEntries() async {
    final db = await _db;
    final rows = await db.query(
      _tableReadingList,
      orderBy: 'updated_at DESC',
    );
    return rows.map(ReadingEntry.fromDbMap).toList();
  }

  @override
  Future<ReadingEntry?> getReadingEntryById(String bookId) async {
    final db = await _db;
    final rows = await db.query(
      _tableReadingList,
      where: 'book_id = ?',
      whereArgs: [bookId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ReadingEntry.fromDbMap(rows.first);
  }

  @override
  Future<void> upsertReadingEntry(ReadingEntry entry) async {
    final db = await _db;
    await db.insert(
      _tableReadingList,
      entry.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteReadingEntry(String bookId) async {
    final db = await _db;
    await db.delete(
      _tableReadingList,
      where: 'book_id = ?',
      whereArgs: [bookId],
    );
  }

  @override
  Future<void> clearReadingEntries() async {
    final db = await _db;
    await db.delete(_tableReadingList);
  }

  @override
  Future<List<ReadingEntry>> getUnsyncedEntries() async {
    final db = await _db;
    final rows = await db.query(
      _tableReadingList,
      where: 'is_synced = ?',
      whereArgs: [0],
      orderBy: 'updated_at ASC',
    );
    return rows.map(ReadingEntry.fromDbMap).toList();
  }

  @override
  Future<void> markSynced(String bookId) async {
    final db = await _db;
    await db.update(
      _tableReadingList,
      {'is_synced': 1},
      where: 'book_id = ?',
      whereArgs: [bookId],
    );
  }
}
