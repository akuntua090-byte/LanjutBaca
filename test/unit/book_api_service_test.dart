import 'dart:convert';

import 'package:lanjut_baca/models/shared_review.dart';
import 'package:lanjut_baca/services/book_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('OpenLibraryBookApiService', () {
    test('searchBooksPage parses docs list and numFound on HTTP 200', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.host, 'openlibrary.org');
        expect(request.url.queryParameters['q'], 'algorithms');
        expect(request.url.queryParameters['limit'], '20');
        return http.Response(
          jsonEncode({
            'numFound': 128,
            'docs': [
              {
                'key': '/works/OL200W',
                'title': 'Introduction to Algorithms',
                'author_name': ['Thomas H. Cormen'],
                'first_publish_year': 2009,
                'cover_i': 888,
                'number_of_pages_median': 1312,
              },
            ],
          }),
          200,
        );
      });

      final service = OpenLibraryBookApiService(client: mockClient);
      final page = await service.searchBooksPage('algorithms');

      expect(page.numFound, 128);
      expect(page.books, hasLength(1));
      expect(page.books.first.title, 'Introduction to Algorithms');
      expect(page.books.first.pageCount, 1312);
    });

    test('searchBooksPage uses title parameter for 1-2 char queries to avoid HTTP 422',
        () async {
      final mockClient = MockClient((request) async {
        expect(request.url.queryParameters['title'], 'ap');
        expect(request.url.queryParameters.containsKey('q'), isFalse);
        return http.Response(
          jsonEncode({
            'numFound': 1,
            'docs': [
              {
                'key': '/works/OL1418251W',
                'title': 'Tarzan of the Apes',
                'author_name': ['Edgar Rice Burroughs'],
              },
            ],
          }),
          200,
        );
      });

      final service = OpenLibraryBookApiService(client: mockClient);
      final page = await service.searchBooksPage('ap');

      expect(page.books, hasLength(1));
      expect(page.books.first.title, 'Tarzan of the Apes');
    });

    test('searchBooksPage falls back to Google Books when Open Library fails',
        () async {
      final mockClient = MockClient((request) async {
        if (request.url.host == 'openlibrary.org') {
          return http.Response('Service Unavailable', 503);
        }
        expect(request.url.host, 'www.googleapis.com');
        expect(request.url.path, '/books/v1/volumes');
        return http.Response(
          jsonEncode({
            'totalItems': 1,
            'items': [
              {
                'id': 'gb123',
                'volumeInfo': {
                  'title': 'Algoritma dan Pemrograman',
                  'authors': ['Rinaldi Munir'],
                  'publishedDate': '2018-05-01',
                  'pageCount': 420,
                  'publisher': 'Informatika',
                  'imageLinks': {
                    'thumbnail': 'http://books.google.com/cover.jpg',
                  },
                },
              },
            ],
          }),
          200,
        );
      });

      final service = OpenLibraryBookApiService(client: mockClient);
      final page = await service.searchBooksPage('algoritma');

      expect(page.books, hasLength(1));
      expect(page.books.first.title, 'Algoritma dan Pemrograman');
      expect(page.books.first.author, 'Rinaldi Munir');
      expect(page.books.first.firstPublishYear, 2018);
      expect(page.books.first.pageCount, 420);
      expect(page.books.first.coverUrl, 'https://books.google.com/cover.jpg');
    });

    test(
        'searchBooksPage falls back to Apple Books when Open Library fails and Google Books returns 429',
        () async {
      final mockClient = MockClient((request) async {
        if (request.url.host == 'openlibrary.org') {
          return http.Response('Blocked', 503);
        }
        if (request.url.host == 'www.googleapis.com') {
          return http.Response('Quota exceeded', 429);
        }
        expect(request.url.host, 'itunes.apple.com');
        return http.Response(
          jsonEncode({
            'resultCount': 1,
            'results': [
              {
                'trackId': 998877,
                'trackName': 'Struktur Data Modern',
                'artistName': 'Budi Raharjo',
                'releaseDate': '2024-03-10T08:00:00Z',
                'artworkUrl100': 'https://example.com/100x100bb.jpg',
                'genres': ['Computers', 'Books'],
              },
            ],
          }),
          200,
        );
      });

      final service = OpenLibraryBookApiService(client: mockClient);
      final page = await service.searchBooksPage('struktur data');

      expect(page.books, hasLength(1));
      expect(page.books.first.title, 'Struktur Data Modern');
      expect(page.books.first.author, 'Budi Raharjo');
      expect(page.books.first.firstPublishYear, 2024);
      expect(page.books.first.coverUrl, 'https://example.com/400x400bb.jpg');
    });

    test('searchBooks throws BookApiException on non-200 status', () async {
      final mockClient = MockClient(
        (_) async => http.Response('Server Error', 503),
      );
      final service = OpenLibraryBookApiService(client: mockClient);

      expect(
        () => service.searchBooks('flutter'),
        throwsA(isA<BookApiException>()),
      );
    });

    test('searchBooks throws timeout BookApiException when request times out',
        () async {
      final mockClient = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      });
      final service = OpenLibraryBookApiService(
        client: mockClient,
        timeout: const Duration(milliseconds: 20),
      );

      expect(
        () => service.searchBooks('slow'),
        throwsA(
          isA<BookApiException>().having((e) => e.isTimeout, 'isTimeout', true),
        ),
      );
    });

    test('shareReview sends POST to campus catalog simulation endpoint',
        () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.host, 'jsonplaceholder.typicode.com');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['judul'], 'Computer Networks');
        expect(body['nilai'], 4);
        expect(body['nama'], 'Anonim');
        return http.Response(
          jsonEncode({...body, 'id': 101}),
          201,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = OpenLibraryBookApiService(client: mockClient);
      final res = await service.shareReview(
        const SharedReviewRequest(
          bookKey: '/works/OL400W',
          title: 'Computer Networks',
          rating: 4,
          notes: 'Bab MAC layer sangat membantu praktikum.',
          authorName: 'Anonim',
        ),
      );

      expect(res.id, 101);
      expect(res.title, 'Computer Networks');
    });
  });
}
