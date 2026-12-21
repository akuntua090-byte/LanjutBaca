import 'package:lanjut_baca/main.dart';
import 'package:lanjut_baca/models/reading_entry.dart';
import 'package:lanjut_baca/services/auth_service.dart';
import 'package:lanjut_baca/widgets/share_review_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

Widget _buildTestApp({
  AuthUser? initialUser,
  FakeBookApiClient? api,
  FakeLocalBookDatabase? db,
  FakePreferencesStorage? prefs,
  FakeReadingRemoteService? remote,
}) {
  return LanjutBacaApp(
    authService: FakeAuthService(initialUser: initialUser),
    apiService: api ?? FakeBookApiClient(booksToReturn: sampleBooks),
    localDatabase: db ?? FakeLocalBookDatabase(),
    preferencesStorage: prefs ?? FakePreferencesStorage(),
    remoteService: remote ?? FakeReadingRemoteService(),
    notificationService: FakeNotificationService(),
    showSplash: false,
  );
}

void main() {
  testWidgets('LoginPage validates empty fields and navigates to RegisterPage',
      (tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('LanjutBaca'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_auth_submit')));
    await tester.pump();
    expect(find.text('Email wajib diisi.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('tab_register')));
    await tester.tap(find.byKey(const Key('tab_register')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('field_name')), findsOneWidget);
    expect(find.text('Buat akun'), findsOneWidget);
  });

  testWidgets(
      'Book card displays sticky status tab and ReadingListPage switches 3 shelves',
      (tester) async {
    final db = FakeLocalBookDatabase();
    await db.upsertReadingEntry(
      ReadingEntry.fromBook(
        sampleBooks[0],
        status: ReadingStatus.reading,
        lastPage: 120,
        isSynced: true,
      ),
    );
    await db.upsertReadingEntry(
      ReadingEntry.fromBook(
        sampleBooks[1],
        status: ReadingStatus.finished,
        isSynced: true,
      ),
    );

    await tester.pumpWidget(
      _buildTestApp(
        initialUser: const AuthUser(
          uid: 'u1',
          email: 'rizki@student.ac.id',
          displayName: 'Rizki Pratama',
        ),
        db: db,
      ),
    );
    await tester.pumpAndSettle();

    // Open Daftar bacaan tab
    await tester.tap(find.byKey(const Key('nav_daftar_bacaan')));
    await tester.pumpAndSettle();

    // Active shelf defaults to Sedang dibaca with yellow sticky tab
    expect(find.text('Clean Architecture'), findsOneWidget);
    expect(find.byKey(const Key('sticky_tab_reading')), findsOneWidget);
    expect(find.text('Halaman 120 dari 432'), findsOneWidget);

    // Switch to Selesai shelf
    await tester.tap(find.byKey(const Key('filter_finished')));
    await tester.pumpAndSettle();
    expect(find.text('Clean Architecture'), findsNothing);
    expect(find.text('Introduction to Algorithms'), findsOneWidget);
    expect(find.byKey(const Key('sticky_tab_finished')), findsOneWidget);
  });

  testWidgets('Empty shelf renders dashed Rak kosong card and Buka Katalog CTA',
      (tester) async {
    await tester.pumpWidget(
      _buildTestApp(
        initialUser: const AuthUser(uid: 'u1', email: 'rizki@student.ac.id'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav_daftar_bacaan')));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada buku di rak ini.'), findsOneWidget);
    expect(find.byKey(const Key('btn_empty_open_catalog')), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_empty_open_catalog')));
    await tester.pumpAndSettle();
    expect(find.text('Mau baca apa\nminggu ini?'), findsOneWidget);
  });

  testWidgets(
      'ShareReviewSheet shows disabled Mengirim state while posting to API',
      (tester) async {
    final api = FakeBookApiClient(
      booksToReturn: sampleBooks,
      shareDelay: const Duration(milliseconds: 250),
    );
    final db = FakeLocalBookDatabase();
    await db.upsertReadingEntry(
      ReadingEntry.fromBook(
        sampleBooks[1],
        status: ReadingStatus.reading,
        review: 'Bab pemrograman dinamis sangat berguna.',
        rating: 4,
        isSynced: true,
      ),
    );

    await tester.pumpWidget(
      _buildTestApp(
        initialUser: const AuthUser(
          uid: 'u1',
          email: 'rizki@student.ac.id',
          displayName: 'Rizki Pratama',
        ),
        api: api,
        db: db,
      ),
    );
    await tester.pumpAndSettle();

    // Open BookDetailPage -> ReviewPage -> ShareReviewSheet
    await tester.ensureVisible(find.text('Introduction to Algorithms').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Introduction to Algorithms').first);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('btn_write_review')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_write_review')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_share_review')));
    await tester.pumpAndSettle();

    expect(find.byType(ShareReviewSheet), findsOneWidget);
    expect(find.text('Kirim ulasan'), findsOneWidget);

    // Tap Kirim ulasan and inspect sending state before delay completes
    await tester.tap(find.byKey(const Key('btn_send_review_post')));
    await tester.pump(const Duration(milliseconds: 40));

    expect(find.text('Mengirim...'), findsOneWidget);
    final btn = tester.widget<FilledButton>(
      find.byKey(const Key('btn_send_review_post')),
    );
    expect(btn.onPressed, isNull);

    // Let POST finish
    await tester.pumpAndSettle();
    expect(api.sharedReviews, hasLength(1));
  });
}
