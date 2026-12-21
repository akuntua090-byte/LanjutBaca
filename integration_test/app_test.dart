import 'package:lanjut_baca/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/fakes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'End-to-end flow: login, search catalog, save book, write review, move to Selesai',
      (tester) async {
    final db = FakeLocalBookDatabase();
    final api = FakeBookApiClient(booksToReturn: sampleBooks);

    await tester.pumpWidget(
      LanjutBacaApp(
        authService: FakeAuthService(),
        apiService: api,
        localDatabase: db,
        preferencesStorage: FakePreferencesStorage(),
        remoteService: FakeReadingRemoteService(),
        notificationService: FakeNotificationService(),
        showSplash: false,
      ),
    );
    await tester.pumpAndSettle();

    // 1. Login
    await tester.enterText(
      find.byKey(const Key('field_email')),
      'mahasiswa@ith.ac.id',
    );
    await tester.enterText(
      find.byKey(const Key('field_password')),
      'rahasia123',
    );
    await tester.tap(find.byKey(const Key('btn_auth_submit')));
    await tester.pumpAndSettle();

    // 2. Search book in Katalog -> SearchResultsPage
    await tester.enterText(
      find.byKey(const Key('field_catalog_search')),
      'Clean Architecture',
    );
    await tester.tap(find.byKey(const Key('btn_catalog_search')));
    await tester.pumpAndSettle();

    expect(find.text('Clean Architecture'), findsWidgets);
    await tester.tap(find.text('Clean Architecture').first);
    await tester.pumpAndSettle();

    // 3. Save to rak (Simpan ke rak -> Ingin dibaca)
    await tester.tap(find.byKey(const Key('btn_save_book')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_confirm_move_shelf')));
    await tester.pumpAndSettle();

    // 4. Write review in ReviewPage
    await tester.tap(find.byKey(const Key('btn_write_review')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rating_5')));
    await tester.enterText(
      find.byKey(const Key('field_book_review')),
      'Referensi wajib untuk mata kuliah RPL.',
    );
    await tester.tap(find.byKey(const Key('btn_save_review')));
    await tester.pumpAndSettle();

    // Back to BookDetailPage and move to Selesai
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_save_book')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('status_finished')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_confirm_move_shelf')));
    await tester.pumpAndSettle();

    // 5. Return to home shell -> Daftar bacaan -> Selesai
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav_daftar_bacaan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_finished')));
    await tester.pumpAndSettle();

    expect(find.text('Clean Architecture'), findsOneWidget);
  });
}
