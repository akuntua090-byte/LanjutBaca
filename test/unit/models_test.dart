import 'package:lanjut_baca/models/book.dart';
import 'package:lanjut_baca/models/reading_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Book model', () {
    test('parses Open Library JSON including median pages and cover URL', () {
      final book = Book.fromOpenLibraryJson({
        'key': '/works/OL45883W',
        'title': 'Clean Code',
        'author_name': ['Robert C. Martin', 'Dean Wampler'],
        'first_publish_year': 2008,
        'cover_i': 123456,
        'number_of_pages_median': 464,
        'isbn': ['9780132350884'],
      });

      expect(book.docId, 'OL45883W');
      expect(book.title, 'Clean Code');
      expect(book.author, 'Robert C. Martin, Dean Wampler');
      expect(book.firstPublishYear, 2008);
      expect(book.pageCount, 464);
      expect(
        book.coverUrl,
        'https://covers.openlibrary.org/b/id/123456-M.jpg',
      );
      expect(book.isbn, '9780132350884');
    });

    test('round-trips toJson and fromJson accurately', () {
      const original = Book(
        key: '/works/OL999W',
        title: 'Database System Concepts',
        author: 'Abraham Silberschatz',
        firstPublishYear: 2019,
        coverId: 555,
        coverUrl: 'https://covers.openlibrary.org/b/id/555-M.jpg',
        isbn: '9780078022159',
        pageCount: 1344,
      );

      final restored = Book.fromJson(original.toJson());
      expect(restored.docId, original.docId);
      expect(restored.title, original.title);
      expect(restored.author, original.author);
      expect(restored.firstPublishYear, 2019);
      expect(restored.pageCount, 1344);
      expect(restored.coverUrl, original.coverUrl);
    });
  });

  group('ReadingEntry model & progress calculation', () {
    test('calculates reading progress ratio accurately', () {
      final entry = ReadingEntry(
        bookId: 'OL200W',
        title: 'Introduction to Algorithms',
        author: 'Thomas H. Cormen',
        status: ReadingStatus.reading,
        pageCount: 1000,
        lastPage: 250,
        updatedAt: DateTime.utc(2026, 12, 16),
      );

      expect(entry.progressRatio, closeTo(0.25, 0.001));

      final finished = entry.copyWith(status: ReadingStatus.finished);
      expect(finished.progressRatio, 1.0);
    });

    test('serializes and deserializes SQLite DB map with progress & shared flag',
        () {
      final entry = ReadingEntry(
        bookId: 'OL100W',
        title: 'Clean Architecture',
        author: 'Robert C. Martin',
        firstPublishYear: 2017,
        status: ReadingStatus.reading,
        review: 'Bab dependency rule sangat jelas.',
        rating: 5,
        pageCount: 432,
        lastPage: 216,
        isShared: true,
        updatedAt: DateTime.utc(2026, 12, 16, 10, 0),
        isSynced: false,
      );

      final dbMap = entry.toDbMap();
      expect(dbMap['is_synced'], 0);
      expect(dbMap['status'], 'reading');
      expect(dbMap['last_page'], 216);
      expect(dbMap['is_shared'], 1);

      final restored = ReadingEntry.fromDbMap(dbMap);
      expect(restored.bookId, 'OL100W');
      expect(restored.status, ReadingStatus.reading);
      expect(restored.review, 'Bab dependency rule sangat jelas.');
      expect(restored.rating, 5);
      expect(restored.lastPage, 216);
      expect(restored.isShared, isTrue);
      expect(restored.isSynced, isFalse);
    });

    test('ReadingStatus.fromValue defaults to wantToRead on unknown input', () {
      expect(ReadingStatus.fromValue('finished'), ReadingStatus.finished);
      expect(ReadingStatus.fromValue('unknown'), ReadingStatus.wantToRead);
    });
  });
}
