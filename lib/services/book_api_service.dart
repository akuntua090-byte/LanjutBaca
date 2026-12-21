import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/book.dart';
import '../models/book_recommendation.dart';
import '../models/shared_review.dart';

class BookApiException implements Exception {
  const BookApiException(
    this.message, {
    this.isTimeout = false,
    this.isOffline = false,
  });

  final String message;
  final bool isTimeout;
  final bool isOffline;

  @override
  String toString() => message;
}

class BookSearchPage {
  const BookSearchPage({
    required this.books,
    required this.numFound,
    required this.page,
  });

  final List<Book> books;
  final int numFound;
  final int page;
}

abstract class BookApiClient {
  Future<List<Book>> searchBooks(String query, {int page = 1});
  Future<BookSearchPage> searchBooksPage(String query, {int page = 1});
  Future<SharedReviewResponse> shareReview(SharedReviewRequest request);
  Future<BookRecommendation> submitRecommendation(
    BookRecommendation recommendation,
  );
}

class OpenLibraryBookApiService implements BookApiClient {
  OpenLibraryBookApiService({
    http.Client? client,
    this.timeout = const Duration(seconds: 9),
    this.googleBooksApiKey = const String.fromEnvironment(
      'GOOGLE_BOOKS_API_KEY',
    ),
    this.enableFallback = true,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;
  final String googleBooksApiKey;
  final bool enableFallback;

  static const _openLibraryHost = 'openlibrary.org';
  static const _googleBooksHost = 'www.googleapis.com';
  static const _appleBooksHost = 'itunes.apple.com';
  static const _campusCatalogEndpoint =
      'https://jsonplaceholder.typicode.com/posts';
  static const _defaultHeaders = <String, String>{
    'Accept': 'application/json',
    'User-Agent': 'LanjutBaca/1.0 (Flutter Mobile App; +https://openlibrary.org)',
  };

  @override
  Future<List<Book>> searchBooks(String query, {int page = 1}) async {
    final result = await searchBooksPage(query, page: page);
    return result.books;
  }

  @override
  Future<BookSearchPage> searchBooksPage(String query, {int page = 1}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return BookSearchPage(books: const <Book>[], numFound: 0, page: page);
    }

    // Open Library menolak parameter `q` jika panjang < 3 karakter (HTTP 422).
    // Untuk 1-2 karakter, gunakan parameter `title` agar tetap merespons HTTP 200.
    final queryParams = <String, String>{
      if (trimmed.length < 3) 'title': trimmed else 'q': trimmed,
      'fields':
          'key,title,author_name,first_publish_year,cover_i,number_of_pages_median',
      'limit': '20',
      'page': '$page',
    };

    final uri = Uri.https(_openLibraryHost, '/search.json', queryParams);

    BookApiException primaryError;
    try {
      final response = await _client
          .get(
            uri,
            headers: _defaultHeaders,
          )
          .timeout(timeout);

      if (response.statusCode != 200) {
        final cuplikan = response.body.length > 400
            ? '${response.body.substring(0, 400)}...'
            : response.body;
        debugPrint('Open Library HTTP ${response.statusCode}');
        debugPrint('URL     : $uri');
        debugPrint('Balasan : $cuplikan');
        primaryError = BookApiException(
          'Server Open Library merespons HTTP ${response.statusCode}. Coba beberapa saat lagi.',
        );
      } else {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          primaryError = const BookApiException(
            'Format respons server tidak valid.',
          );
        } else {
          final docs = decoded['docs'];
          final numFound = decoded['numFound'] is int
              ? decoded['numFound'] as int
              : (docs is List ? docs.length : 0);

          if (docs is! List) {
            return BookSearchPage(
              books: const <Book>[],
              numFound: numFound,
              page: page,
            );
          }

          final books = docs
              .whereType<Map<String, dynamic>>()
              .map(Book.fromOpenLibraryJson)
              .toList();

          return BookSearchPage(books: books, numFound: numFound, page: page);
        }
      }
    } on TimeoutException {
      primaryError = const BookApiException(
        'Batas tunggu habis saat menghubungi Open Library. Hasil di bawah diambil dari penyimpanan perangkat jika tersedia.',
        isTimeout: true,
      );
    } on SocketException catch (e) {
      final detail = e.osError?.message ?? e.message;
      debugPrint('Open Library SocketException: $detail');
      primaryError = BookApiException(
        'Tidak dapat terhubung ke Open Library ($detail).',
        isOffline: true,
      );
    } on HandshakeException {
      primaryError = const BookApiException(
        'Koneksi aman (SSL/TLS) ke Open Library gagal. Periksa jaringan atau waktu perangkat.',
      );
    } on TlsException {
      primaryError = const BookApiException(
        'Koneksi aman (SSL/TLS) ke Open Library gagal. Periksa jaringan atau waktu perangkat.',
      );
    } on HttpException catch (e) {
      primaryError = BookApiException(
        'Gagal berkomunikasi dengan Open Library (${e.message}).',
      );
    } on http.ClientException catch (e) {
      primaryError = BookApiException(
        'Gagal terhubung ke Open Library (${e.message}).',
        isOffline: true,
      );
    } on FormatException {
      primaryError = const BookApiException(
        'Data dari server tidak dapat dibaca.',
      );
    }

    // Rantai cadangan otomatis saat Open Library gagal dijangkau di data seluler:
    // 1) Google Books API (optimal jika kuota tersedia / diberi API key)
    // 2) Apple Books Search API (100% gratis, tanpa API key, tidak kena 429)
    if (enableFallback) {
      final googleResult = await _tryGoogleBooksFallback(trimmed, page: page);
      if (googleResult != null) {
        return googleResult;
      }
      final appleResult = await _tryAppleBooksFallback(trimmed, page: page);
      if (appleResult != null) {
        return appleResult;
      }
    }

    throw primaryError;
  }

  Future<BookSearchPage?> _tryGoogleBooksFallback(
    String query, {
    required int page,
  }) async {
    final startIndex = ((page - 1) * 20).clamp(0, 1000);
    final params = <String, String>{
      'q': query,
      'maxResults': '20',
      'startIndex': '$startIndex',
      if (googleBooksApiKey.trim().isNotEmpty) 'key': googleBooksApiKey.trim(),
    };

    final uri = Uri.https(_googleBooksHost, '/books/v1/volumes', params);

    try {
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(timeout);

      if (response.statusCode != 200) {
        debugPrint('Google Books fallback HTTP ${response.statusCode}');
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;

      final totalItems = decoded['totalItems'] is int
          ? decoded['totalItems'] as int
          : 0;
      final items = decoded['items'];
      if (items is! List) {
        return BookSearchPage(
          books: const <Book>[],
          numFound: totalItems,
          page: page,
        );
      }

      final books = items
          .whereType<Map<String, dynamic>>()
          .map(Book.fromGoogleBooksJson)
          .toList();

      return BookSearchPage(
        books: books,
        numFound: totalItems > 0 ? totalItems : books.length,
        page: page,
      );
    } catch (e) {
      debugPrint('Google Books fallback gagal: $e');
      return null;
    }
  }

  Future<BookSearchPage?> _tryAppleBooksFallback(
    String query, {
    required int page,
  }) async {
    final offset = ((page - 1) * 20).clamp(0, 200);
    final uri = Uri.https(_appleBooksHost, '/search', {
      'term': query,
      'entity': 'ebook',
      'limit': '20',
      'offset': '$offset',
    });

    try {
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(timeout);

      if (response.statusCode != 200) {
        debugPrint('Apple Books fallback HTTP ${response.statusCode}');
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;

      final results = decoded['results'];
      if (results is! List) {
        return BookSearchPage(
          books: const <Book>[],
          numFound: 0,
          page: page,
        );
      }

      final books = results
          .whereType<Map<String, dynamic>>()
          .map(Book.fromItunesJson)
          .toList();

      return BookSearchPage(
        books: books,
        numFound: books.length,
        page: page,
      );
    } catch (e) {
      debugPrint('Apple Books fallback gagal: $e');
      return null;
    }
  }

  @override
  Future<SharedReviewResponse> shareReview(SharedReviewRequest request) async {
    final uri = Uri.parse(_campusCatalogEndpoint);

    try {
      final response = await _client
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json; charset=UTF-8',
              'Accept': 'application/json',
            },
            body: jsonEncode(request.toJson()),
          )
          .timeout(timeout);

      if (response.statusCode != 201 && response.statusCode != 200) {
        throw BookApiException(
          'Gagal mengirim ulasan (HTTP ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);
      final id = decoded is Map<String, dynamic> && decoded['id'] is int
          ? decoded['id'] as int
          : 101;

      return SharedReviewResponse(
        id: id,
        bookKey: request.bookKey,
        title: request.title,
        sentAt: DateTime.now(),
      );
    } on TimeoutException {
      throw const BookApiException(
        'Pengiriman ulasan habis waktu. Ulasan lokal tetap aman.',
        isTimeout: true,
      );
    } on SocketException {
      throw const BookApiException(
        'Tidak ada koneksi internet. Ulasan lokal tetap aman.',
        isOffline: true,
      );
    } on FormatException {
      throw const BookApiException('Respons server tidak dapat dibaca.');
    }
  }

  @override
  Future<BookRecommendation> submitRecommendation(
    BookRecommendation recommendation,
  ) async {
    final uri = Uri.parse(_campusCatalogEndpoint);

    try {
      final response = await _client
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json; charset=UTF-8',
              'Accept': 'application/json',
            },
            body: jsonEncode(recommendation.toJson()),
          )
          .timeout(timeout);

      if (response.statusCode != 201 && response.statusCode != 200) {
        throw BookApiException(
          'Gagal mengirim usulan buku (HTTP ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const BookApiException('Respons server tidak valid.');
      }

      return BookRecommendation.fromJson({
        ...recommendation.toJson(),
        ...decoded,
      });
    } on TimeoutException {
      throw const BookApiException(
        'Pengiriman usulan habis waktu. Coba lagi saat koneksi stabil.',
        isTimeout: true,
      );
    } on SocketException {
      throw const BookApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        isOffline: true,
      );
    } on FormatException {
      throw const BookApiException('Respons server tidak dapat dibaca.');
    }
  }
}
