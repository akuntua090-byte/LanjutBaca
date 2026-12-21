import 'book.dart';

enum ReadingStatus {
  wantToRead('want_to_read', 'Ingin dibaca'),
  reading('reading', 'Sedang dibaca'),
  finished('finished', 'Selesai');

  const ReadingStatus(this.value, this.label);

  final String value;
  final String label;

  static ReadingStatus fromValue(String? raw) {
    for (final status in ReadingStatus.values) {
      if (status.value == raw) return status;
    }
    return ReadingStatus.wantToRead;
  }
}

class ReadingEntry {
  const ReadingEntry({
    required this.bookId,
    required this.title,
    required this.author,
    this.firstPublishYear,
    this.coverUrl,
    required this.status,
    this.review = '',
    this.rating = 0,
    required this.updatedAt,
    this.isSynced = false,
    this.pageCount,
    this.lastPage = 0,
    this.lastOpenedAt,
    this.isShared = false,
  });

  final String bookId;
  final String title;
  final String author;
  final int? firstPublishYear;
  final String? coverUrl;
  final ReadingStatus status;
  final String review;
  final int rating;
  final DateTime updatedAt;
  final bool isSynced;
  final int? pageCount;
  final int lastPage;
  final DateTime? lastOpenedAt;
  final bool isShared;

  bool get hasReview => review.trim().isNotEmpty;

  int get effectiveTotalPages =>
      (pageCount != null && pageCount! > 0) ? pageCount! : 320;

  double get progressRatio {
    if (status == ReadingStatus.finished) return 1.0;
    final total = effectiveTotalPages;
    if (total <= 0) return 0.0;
    return (lastPage / total).clamp(0.0, 1.0);
  }

  factory ReadingEntry.fromBook(
    Book book, {
    ReadingStatus status = ReadingStatus.wantToRead,
    String review = '',
    int rating = 0,
    bool isSynced = false,
    int lastPage = 0,
    bool isShared = false,
  }) {
    final now = DateTime.now();
    return ReadingEntry(
      bookId: book.docId,
      title: book.title,
      author: book.author,
      firstPublishYear: book.firstPublishYear,
      coverUrl: book.coverUrl,
      status: status,
      review: review,
      rating: rating,
      updatedAt: now,
      isSynced: isSynced,
      pageCount: book.pageCount,
      lastPage: status == ReadingStatus.finished && book.pageCount != null
          ? book.pageCount!
          : lastPage,
      lastOpenedAt: now,
      isShared: isShared,
    );
  }

  Book toBook() => Book(
        key: '/works/$bookId',
        title: title,
        author: author,
        firstPublishYear: firstPublishYear,
        coverUrl: coverUrl,
        pageCount: pageCount,
      );

  ReadingEntry copyWith({
    ReadingStatus? status,
    String? review,
    int? rating,
    DateTime? updatedAt,
    bool? isSynced,
    int? pageCount,
    int? lastPage,
    DateTime? lastOpenedAt,
    bool? isShared,
  }) {
    return ReadingEntry(
      bookId: bookId,
      title: title,
      author: author,
      firstPublishYear: firstPublishYear,
      coverUrl: coverUrl,
      status: status ?? this.status,
      review: review ?? this.review,
      rating: rating ?? this.rating,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
      pageCount: pageCount ?? this.pageCount,
      lastPage: lastPage ?? this.lastPage,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      isShared: isShared ?? this.isShared,
    );
  }

  factory ReadingEntry.fromJson(Map<String, dynamic> json, {String? id}) {
    final rawUpdated = json['updatedAt'];
    DateTime parsedDate;
    if (rawUpdated is String) {
      parsedDate = DateTime.tryParse(rawUpdated) ?? DateTime.now();
    } else if (rawUpdated is int) {
      parsedDate = DateTime.fromMillisecondsSinceEpoch(rawUpdated);
    } else {
      parsedDate = DateTime.now();
    }

    return ReadingEntry(
      bookId: id ?? (json['bookId'] as String? ?? ''),
      title: json['title'] as String? ?? 'Tanpa Judul',
      author: json['author'] as String? ?? 'Penulis tidak diketahui',
      firstPublishYear: json['firstPublishYear'] as int?,
      coverUrl: json['coverUrl'] as String?,
      status: ReadingStatus.fromValue(json['status'] as String?),
      review: json['review'] as String? ?? '',
      rating: (json['rating'] as int?)?.clamp(0, 5) ?? 0,
      updatedAt: parsedDate,
      isSynced: json['isSynced'] as bool? ?? true,
      pageCount: json['pageCount'] as int?,
      lastPage: (json['lastPage'] as int?) ?? 0,
      lastOpenedAt: json['lastOpenedAt'] is String
          ? DateTime.tryParse(json['lastOpenedAt'] as String)
          : parsedDate,
      isShared: json['isShared'] as bool? ?? false,
    );
  }

  /// Complete Firestore payload synced across devices.
  Map<String, dynamic> toJson() => {
        'bookId': bookId,
        'title': title.length > 300 ? title.substring(0, 300) : title,
        'author': author.length > 300 ? author.substring(0, 300) : author,
        'firstPublishYear': firstPublishYear,
        'coverUrl': coverUrl,
        'status': status.value,
        'review': review.length > 2000 ? review.substring(0, 2000) : review,
        'rating': rating.clamp(0, 5),
        'pageCount': pageCount,
        'lastPage': lastPage.clamp(0, 50000),
        'lastOpenedAt': (lastOpenedAt ?? updatedAt).toIso8601String(),
        'isShared': isShared,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ReadingEntry.fromDbMap(Map<String, dynamic> map) {
    final updated =
        DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now();
    final opened = map['last_opened_at'] is String
        ? DateTime.tryParse(map['last_opened_at'] as String)
        : null;

    return ReadingEntry(
      bookId: map['book_id'] as String,
      title: map['title'] as String,
      author: map['author'] as String,
      firstPublishYear: map['first_publish_year'] as int?,
      coverUrl: map['cover_url'] as String?,
      status: ReadingStatus.fromValue(map['status'] as String?),
      review: map['review'] as String? ?? '',
      rating: (map['rating'] as int?)?.clamp(0, 5) ?? 0,
      updatedAt: updated,
      isSynced: (map['is_synced'] as int? ?? 0) == 1,
      pageCount: map['page_count'] as int?,
      lastPage: (map['last_page'] as int?) ?? 0,
      lastOpenedAt: opened ?? updated,
      isShared: (map['is_shared'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toDbMap() => {
        'book_id': bookId,
        'title': title,
        'author': author,
        'first_publish_year': firstPublishYear,
        'cover_url': coverUrl,
        'status': status.value,
        'review': review,
        'rating': rating.clamp(0, 5),
        'updated_at': updatedAt.toIso8601String(),
        'is_synced': isSynced ? 1 : 0,
        'page_count': pageCount,
        'last_page': lastPage,
        'last_opened_at': (lastOpenedAt ?? updatedAt).toIso8601String(),
        'is_shared': isShared ? 1 : 0,
      };
}
