class Book {
  const Book({
    required this.key,
    required this.title,
    required this.author,
    this.firstPublishYear,
    this.coverId,
    this.coverUrl,
    this.isbn,
    this.pageCount,
    this.publisher,
    this.subjects = const <String>[],
  });

  final String key;
  final String title;
  final String author;
  final int? firstPublishYear;
  final int? coverId;
  final String? coverUrl;
  final String? isbn;
  final int? pageCount;
  final String? publisher;
  final List<String> subjects;

  /// Safe identifier suitable for SQLite primary keys and Firestore document IDs.
  String get docId => sanitizeBookId(key);

  static String sanitizeBookId(String rawKey) {
    final cleaned = rawKey
        .replaceAll('/works/', '')
        .replaceAll('/', '_')
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    return cleaned.isEmpty ? 'unknown_book' : cleaned;
  }

  static String? buildCoverUrl(int? coverId) {
    if (coverId == null || coverId <= 0) return null;
    return 'https://covers.openlibrary.org/b/id/$coverId-M.jpg';
  }

  factory Book.fromOpenLibraryJson(Map<String, dynamic> json) {
    final rawAuthors = json['author_name'];
    String author = 'Penulis tidak diketahui';
    if (rawAuthors is List && rawAuthors.isNotEmpty) {
      author = rawAuthors.whereType<String>().take(2).join(', ');
      if (author.trim().isEmpty) {
        author = 'Penulis tidak diketahui';
      }
    }

    final rawIsbn = json['isbn'];
    String? isbn;
    if (rawIsbn is List && rawIsbn.isNotEmpty && rawIsbn.first is String) {
      isbn = rawIsbn.first as String;
    }

    final rawPublishers = json['publisher'];
    String? publisher;
    if (rawPublishers is List &&
        rawPublishers.isNotEmpty &&
        rawPublishers.first is String) {
      publisher = (rawPublishers.first as String).trim();
    }

    final rawSubjects = json['subject'];
    final subjects = <String>[];
    if (rawSubjects is List) {
      for (final item in rawSubjects.whereType<String>()) {
        final trimmed = item.trim();
        if (trimmed.isNotEmpty && trimmed.length <= 28) {
          subjects.add(trimmed);
          if (subjects.length >= 4) break;
        }
      }
    }

    final coverId = json['cover_i'] is int ? json['cover_i'] as int : null;
    final year = json['first_publish_year'] is int
        ? json['first_publish_year'] as int
        : null;
    final pageCount = json['number_of_pages_median'] is int
        ? json['number_of_pages_median'] as int
        : null;

    return Book(
      key: (json['key'] as String?)?.trim().isNotEmpty == true
          ? (json['key'] as String).trim()
          : '/works/${(json['title'] ?? 'book').hashCode}',
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? (json['title'] as String).trim()
          : 'Tanpa Judul',
      author: author,
      firstPublishYear: year,
      coverId: coverId,
      coverUrl: buildCoverUrl(coverId),
      isbn: isbn,
      pageCount: pageCount,
      publisher: publisher,
      subjects: subjects,
    );
  }

  /// Parses a single volume item from Google Books API (`/books/v1/volumes`).
  factory Book.fromGoogleBooksJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim();
    final info = json['volumeInfo'] is Map<String, dynamic>
        ? json['volumeInfo'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final rawAuthors = info['authors'];
    String author = 'Penulis tidak diketahui';
    if (rawAuthors is List && rawAuthors.isNotEmpty) {
      author = rawAuthors.whereType<String>().take(2).join(', ');
      if (author.trim().isEmpty) {
        author = 'Penulis tidak diketahui';
      }
    }

    int? year;
    final publishedDate = info['publishedDate'] as String?;
    if (publishedDate != null && publishedDate.length >= 4) {
      year = int.tryParse(publishedDate.substring(0, 4));
    }

    String? coverUrl;
    final imageLinks = info['imageLinks'];
    if (imageLinks is Map<String, dynamic>) {
      final rawUrl = (imageLinks['thumbnail'] as String?) ??
          (imageLinks['smallThumbnail'] as String?);
      if (rawUrl != null && rawUrl.trim().isNotEmpty) {
        coverUrl = rawUrl.trim().replaceFirst('http://', 'https://');
      }
    }

    String? isbn;
    final identifiers = info['industryIdentifiers'];
    if (identifiers is List) {
      for (final item in identifiers.whereType<Map<String, dynamic>>()) {
        final value = item['identifier'] as String?;
        if (value != null && value.trim().isNotEmpty) {
          isbn = value.trim();
          if (item['type'] == 'ISBN_13') break;
        }
      }
    }

    final rawCategories = info['categories'];
    final subjects = rawCategories is List
        ? rawCategories
            .whereType<String>()
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .take(4)
            .toList()
        : const <String>[];

    final pageCount =
        info['pageCount'] is int ? info['pageCount'] as int : null;
    final publisher = (info['publisher'] as String?)?.trim();
    final title = (info['title'] as String?)?.trim().isNotEmpty == true
        ? (info['title'] as String).trim()
        : 'Tanpa Judul';

    return Book(
      key: id != null && id.isNotEmpty
          ? '/gbooks/$id'
          : '/gbooks/${title.hashCode}',
      title: title,
      author: author,
      firstPublishYear: year,
      coverUrl: coverUrl,
      isbn: isbn,
      pageCount: pageCount,
      publisher: publisher,
      subjects: subjects,
    );
  }

  /// Parses a single ebook item from Apple Books / iTunes Search API
  /// (`https://itunes.apple.com/search?entity=ebook`), keyless public fallback.
  factory Book.fromItunesJson(Map<String, dynamic> json) {
    final trackId = json['trackId'];
    final title = (json['trackName'] as String?)?.trim().isNotEmpty == true
        ? (json['trackName'] as String).trim()
        : 'Tanpa Judul';
    final author = (json['artistName'] as String?)?.trim().isNotEmpty == true
        ? (json['artistName'] as String).trim()
        : 'Penulis tidak diketahui';

    int? year;
    final releaseDate = json['releaseDate'] as String?;
    if (releaseDate != null && releaseDate.length >= 4) {
      year = int.tryParse(releaseDate.substring(0, 4));
    }

    String? coverUrl;
    final rawArt = (json['artworkUrl100'] as String?) ??
        (json['artworkUrl60'] as String?);
    if (rawArt != null && rawArt.trim().isNotEmpty) {
      // Upgrade 100x100 thumbnail to sharper 400x400 cover when available.
      coverUrl = rawArt
          .trim()
          .replaceFirst('http://', 'https://')
          .replaceFirst('100x100bb', '400x400bb');
    }

    final rawGenres = json['genres'];
    final subjects = rawGenres is List
        ? rawGenres
            .whereType<String>()
            .map((g) => g.trim())
            .where((g) => g.isNotEmpty && g.toLowerCase() != 'books')
            .take(4)
            .toList()
        : const <String>[];

    return Book(
      key: trackId != null ? '/apple/$trackId' : '/apple/${title.hashCode}',
      title: title,
      author: author,
      firstPublishYear: year,
      coverUrl: coverUrl,
      subjects: subjects,
    );
  }

  factory Book.fromJson(Map<String, dynamic> json) {
    final coverId = json['coverId'] is int ? json['coverId'] as int : null;
    final rawSubjects = json['subjects'];
    final subjects = rawSubjects is List
        ? rawSubjects.whereType<String>().toList()
        : const <String>[];

    return Book(
      key: json['key'] as String? ?? '',
      title: json['title'] as String? ?? 'Tanpa Judul',
      author: json['author'] as String? ?? 'Penulis tidak diketahui',
      firstPublishYear: json['firstPublishYear'] as int?,
      coverId: coverId,
      coverUrl: json['coverUrl'] as String? ?? buildCoverUrl(coverId),
      isbn: json['isbn'] as String?,
      pageCount: json['pageCount'] as int?,
      publisher: json['publisher'] as String?,
      subjects: subjects,
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'title': title,
        'author': author,
        'firstPublishYear': firstPublishYear,
        'coverId': coverId,
        'coverUrl': coverUrl,
        'isbn': isbn,
        'pageCount': pageCount,
        'publisher': publisher,
        'subjects': subjects,
      };

  factory Book.fromDbMap(Map<String, dynamic> map) {
    final coverId = map['cover_id'] as int?;
    final rawSubjects = map['subjects'] as String?;
    final subjects = (rawSubjects != null && rawSubjects.isNotEmpty)
        ? rawSubjects.split('|').where((s) => s.isNotEmpty).toList()
        : const <String>[];

    return Book(
      key: map['book_key'] as String,
      title: map['title'] as String,
      author: map['author'] as String,
      firstPublishYear: map['first_publish_year'] as int?,
      coverId: coverId,
      coverUrl: map['cover_url'] as String? ?? buildCoverUrl(coverId),
      isbn: map['isbn'] as String?,
      pageCount: map['page_count'] as int?,
      publisher: map['publisher'] as String?,
      subjects: subjects,
    );
  }

  Map<String, dynamic> toDbMap(String query, {DateTime? cachedAt}) => {
        'book_key': key,
        'query': query.trim().toLowerCase(),
        'title': title,
        'author': author,
        'first_publish_year': firstPublishYear,
        'cover_id': coverId,
        'cover_url': coverUrl,
        'isbn': isbn,
        'page_count': pageCount,
        'publisher': publisher,
        'subjects': subjects.join('|'),
        'cached_at': (cachedAt ?? DateTime.now()).toIso8601String(),
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Book &&
          runtimeType == other.runtimeType &&
          docId == other.docId &&
          title == other.title;

  @override
  int get hashCode => Object.hash(docId, title);
}
