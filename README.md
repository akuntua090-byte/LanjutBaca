# LanjutBaca — Katalog Buku & Pelacak Daftar Bacaan Pribadi

Aplikasi Android Flutter untuk **Proyek Akhir Pemrograman Mobile (BAB XIV — Soal C)**. Pengguna dapat mencari buku dari katalog online (Open Library dengan fallback otomatis Google Books & Apple Books), menyimpan buku ke 3 rak bacaan (*Ingin dibaca*, *Sedang dibaca*, *Selesai*), mencatat progres halaman, menulis & membagikan ulasan buku, serta menyinkronkan data secara offline-first ke Cloud Firestore.

## Anggota Kelompok & Pembagian Tugas

| No | Nama | NIM | Pembagian Tugas |
|----|------|-----|-----------------|
| 1  | *(Isi nama anggota 1)* | *(Isi NIM)* | Setup proyek, tema & aset LanjutBaca, widget reusable, navigasi utama (Prak. 6) |
| 2  | *(Isi nama anggota 2)* | *(Isi NIM)* | Model data, Provider State, REST API (GET/POST), SQLite & `shared_preferences` (Prak. 7–9) |
| 3  | *(Isi nama anggota 3)* | *(Isi NIM)* | Firebase Auth, Firestore CRUD + Security Rules, FCM/Notifikasi, Testing & Build Release (Prak. 10–12) |

## Fitur Utama

1. **Autentikasi Firebase (`AuthGate`, `LoginPage`, `RegisterPage`)**: Registrasi, login, reset kata sandi, dan sesi persisten dengan isolasi data rak per akun.
2. **Katalog & Pencarian Buku (`CatalogPage`, `SearchResultsPage`)**: Pencarian buku (`GET`) dengan `FutureBuilder` untuk loading/error/kosong/timeout, 3-tier fallback API (Open Library → Google Books → Apple Books), riwayat pencarian, mode tampilan Daftar/Petak (`shared_preferences`), serta cache offline SQLite (pembersihan otomatis > 7 hari).
3. **Detail Buku & Pelacak Halaman (`BookDetailPage`)**: Passing objek model `Book`, pemindahan status rak (`Ingin dibaca`, `Sedang dibaca`, `Selesai`), slider & input halaman terakhir, serta ringkasan buku.
4. **Daftar Bacaan Offline-First (`ReadingListPage`)**: Segmen 3 rak dengan *sticky index tabs* (Pink, Kuning, Hijau), pengurutan rak, penyimpanan lokal SQLite, pembaruan realtime Firestore (`StreamBuilder`), dan sinkronisasi otomatis/manual.
5. **Ulasan & Berbagi (`ReviewPage`, `ShareReviewSheet`)**: Penilaian 1–5 bintang, catatan ulasan pribadi hingga 1000 karakter, dan pengiriman ulasan (`POST`) dengan opsi anonimitas tanpa menghapus salinan lokal jika gagal.
6. **Profil, Pengaturan & Notifikasi (`ProfilePage`, `SettingsPage`, `NotificationsPage`)**: Grafik buku selesai per bulan, tema Terang/Gelap/Sistem, skala teks Kecil/Sedang/Besar, pengingat bacaan 7 hari, penyimpanan notifikasi realtime di Firestore, serta notifikasi lokal & FCM.

## Struktur Folder

```text
lanjut_baca/
├── assets/
│   ├── fonts/               # Poppins (Regular, Medium, SemiBold, Bold)
│   └── icon/                # app_icon.png & splash.png (Maskot Burung Hantu LanjutBaca)
├── lib/
│   ├── main.dart            # LanjutBacaApp & MultiProvider
│   ├── auth_gate.dart       # Routing Splash -> Auth -> Notifikasi -> MainShell
│   ├── firebase_options.dart
│   ├── models/              # Book, ReadingEntry, SharedReview, AppNotification, BookRecommendation
│   ├── state/               # AuthState, CatalogState, PreferencesState, ReadingListState
│   ├── services/            # OpenLibraryBookApiService, FirestoreReadingService, FirebaseAuthService, FcmService
│   ├── storage/             # SharedPreferencesStorage, SqfliteBookDatabase (lanjut_baca.db)
│   ├── theme/               # AppTheme (Light & Dark Deep Tinta palette)
│   ├── widgets/             # LanjutBacaBookCover, FloatingBottomNav, ShelfSegmentBar, sheets, illustrations
│   └── pages/               # 13 layar lengkap (Splash, Login, Register, Katalog, Pencarian, Detail, Rak, Ulasan, Notifikasi, Profil, Pengaturan)
├── test/
│   ├── helpers/             # Fakes untuk unit, widget, dan integration test
│   ├── unit/                # Unit test model, API fallback, dan state
│   └── widget/              # Widget test alur UI utama
├── integration_test/        # End-to-end integration test
├── tool/                    # Skrip quality gate & build release (release.ps1, release.sh)
└── firestore.rules          # Security Rules berbasis uid
```

## Endpoint API

- **GET Pencarian Buku (Utama):** `https://openlibrary.org/search.json?q={query}&fields=key,title,author_name,first_publish_year,cover_i,number_of_pages_median&limit=20&page={page}`
- **GET Fallback #1:** `https://www.googleapis.com/books/v1/volumes?q={query}&maxResults=20`
- **GET Fallback #2:** `https://itunes.apple.com/search?term={query}&entity=ebook&limit=20`
- **POST Berbagi Ulasan:** `https://jsonplaceholder.typicode.com/posts`

## Struktur Data

### SQLite (`lanjut_baca.db`)
1. **`cached_books`**: `book_key (PK)`, `query`, `title`, `author`, `first_publish_year`, `cover_id`, `cover_url`, `isbn`, `page_count`, `publisher`, `subjects`, `cached_at`
2. **`reading_list`**: `book_id (PK)`, `title`, `author`, `first_publish_year`, `cover_url`, `status`, `review`, `rating`, `updated_at`, `is_synced`, `page_count`, `last_page`, `last_opened_at`, `is_shared`

### Cloud Firestore
- `users/{uid}`: `email`, `displayName`, `fcmToken`, `readingReminderEnabled`, `updatedAt`
- `users/{uid}/reading_list/{bookId}`: `bookId`, `title`, `author`, `firstPublishYear`, `coverUrl`, `status`, `review`, `rating`, `pageCount`, `lastPage`, `lastOpenedAt`, `isShared`, `updatedAt`
- `users/{uid}/notifications/{notifId}`: `id`, `title`, `body`, `type`, `isRead`, `bookId`, `bookTitle`, `coverUrl`, `createdAt`

## Cara Menjalankan Aplikasi

```bash
flutter pub get
flutter run
```

*(Firebase Android App terdaftar pada `id.ac.ith.lanjut_baca` — `LanjutBaca Android`.)*

## Cara Menjalankan Pengujian & Build Release

```bash
# Quality gate
flutter analyze
flutter test

# Integration test (dengan emulator/perangkat terhubung)
flutter test integration_test/app_test.dart

# Build release (pastikan android/key.properties sudah dibuat di lokal & tidak di-commit)
powershell -ExecutionPolicy Bypass -File tool/release.ps1
```
