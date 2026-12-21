import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../models/reading_entry.dart';
import '../state/catalog_state.dart';
import '../state/preferences_state.dart';
import '../state/reading_list_state.dart';
import '../theme/app_theme.dart';
import '../widgets/book_cover.dart';
import '../widgets/lanjut_baca_illustrations.dart';
import '../widgets/move_shelf_sheet.dart';
import '../widgets/status_pill.dart';
import 'book_detail_page.dart';

/// Pages 9, 10, 11: Open Library Search Results with all states:
/// Loading (5 skeletons), Loaded (with sticky tabs, + quick add & infinite
/// scroll), Empty (dashed shelf + 3 suggestions + English tip), and
/// Offline/Timeout (black banner + error card + cached SQLite results).
class SearchResultsPage extends StatefulWidget {
  const SearchResultsPage({
    super.key,
    required this.initialQuery,
  });

  final String initialQuery;

  @override
  State<SearchResultsPage> createState() => _SearchResultsPageState();
}

class _SearchResultsPageState extends State<SearchResultsPage> {
  late final TextEditingController _controller;
  final ScrollController _scrollController = ScrollController();

  static const _emptySuggestions = <String>[
    'algoritma',
    'komputasi kuantum',
    'topologi',
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final catalog = context.read<CatalogState>();
      if (widget.initialQuery.trim().isNotEmpty &&
          catalog.currentQuery.toLowerCase() !=
              widget.initialQuery.trim().toLowerCase()) {
        catalog.search(widget.initialQuery);
      } else if (catalog.status == SearchViewStatus.idle &&
          widget.initialQuery.trim().isNotEmpty) {
        catalog.search(widget.initialQuery);
      }
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 220) {
      context.read<CatalogState>().loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _runSearch(String query) {
    final cleaned = query.trim();
    if (cleaned.isEmpty) return;
    _controller.text = cleaned;
    _controller.selection = TextSelection.collapsed(offset: cleaned.length);
    FocusScope.of(context).unfocus();
    context.read<CatalogState>().search(cleaned);
  }

  void _openDetail(Book book) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BookDetailPage(book: book),
      ),
    );
  }

  String _formatRelativeTime(DateTime? ts) {
    if (ts == null) return 'Baru saja';
    final diff = DateTime.now().difference(ts);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final catalog = context.watch<CatalogState>();
    final isGrid = context.select<PreferencesState, bool>((s) => s.isGridView);

    final isOfflineOrTimeout = catalog.status == SearchViewStatus.offline ||
        catalog.status == SearchViewStatus.timeout;
    final hasAnyError =
        isOfflineOrTimeout || catalog.status == SearchViewStatus.error;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Page 11: Dark top strip (pita hitam) only when offline / timeout
            if (isOfflineOrTimeout)
              Container(
                width: double.infinity,
                color: AppColors.tinta,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 11,
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.wifi_off_rounded,
                      size: 17,
                      color: AppColors.tabYellow,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tidak ada koneksi. Menampilkan hasil tersimpan.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Top Search App Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.chevron_left_rounded,
                      size: 30,
                      color: p.ink,
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(
                          color: hasAnyError ? p.hairline : p.nila,
                          width: hasAnyError ? 1 : 1.4,
                        ),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 14),
                          Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: hasAnyError ? p.inkMuted : p.nila,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              key: const Key('field_search_results_input'),
                              controller: _controller,
                              textInputAction: TextInputAction.search,
                              onChanged: (val) {
                                context
                                    .read<CatalogState>()
                                    .onQueryChanged(val);
                              },
                              onSubmitted: _runSearch,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: p.ink,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Cari judul atau penulis',
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _controller,
                            builder: (context, value, _) {
                              if (value.text.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Material(
                                  color: p.nilaSoft,
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: _controller.clear,
                                    child: Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: p.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: FutureBuilder<CatalogSearchResult>(
                future: catalog.searchFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting ||
                      catalog.searchFuture == null) {
                    return _buildLoadingSkeletons(context);
                  }

                  if (snapshot.hasError) {
                    return _buildOfflineOrTimeoutState(
                      context,
                      catalog,
                      errorMessageOverride: '${snapshot.error}',
                    );
                  }

                  final result = snapshot.data;
                  if (result == null) {
                    return _buildEmptyState(context);
                  }

                  if (result.warningMessage != null ||
                      catalog.status == SearchViewStatus.offline ||
                      catalog.status == SearchViewStatus.timeout ||
                      catalog.status == SearchViewStatus.error) {
                    return _buildOfflineOrTimeoutState(
                      context,
                      catalog,
                      booksOverride: result.books,
                      errorMessageOverride: result.warningMessage,
                    );
                  }

                  if (result.books.isEmpty && catalog.results.isEmpty) {
                    return _buildEmptyState(context);
                  }

                  return _buildLoadedState(context, catalog, isGrid);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Page 20: "Lima kartu kerangka abu-abu" while loading.
  Widget _buildLoadingSkeletons(BuildContext context) {
    final p = context.palette;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: 5,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _SkeletonBookCard(palette: p),
    );
  }

  /// Page 10: Empty search result state.
  Widget _buildEmptyState(BuildContext context) {
    final p = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 40).clamp(0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  children: [
                    const SizedBox(height: 36),
                    const EmptyShelfIllustration(),
                    const SizedBox(height: 24),
                    Text(
                      'Rak ini kosong untuk kata itu.',
                      textAlign: TextAlign.center,
                      style: AppTheme.sectionTitle(context)
                          .copyWith(fontSize: 20),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Open Library tidak punya judul yang cocok. Coba kata yang lebih umum, atau mulai dari salah satu ini.',
                      textAlign: TextAlign.center,
                      style: AppTheme.body(context, color: p.inkMuted)
                          .copyWith(fontSize: 14.5),
                    ),
                    const SizedBox(height: 22),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: _emptySuggestions
                          .map(
                            (word) => SoftPillChip(
                              label: word,
                              outlined: true,
                              onTap: () => _runSearch(word),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 36),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.nilaSoft,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                  ),
                  child: Text(
                    'Pencarian memakai bahasa Inggris. Judul buku kuliah biasanya lebih mudah ditemukan dengan nama penulisnya.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: p.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Page 11: Offline / Timeout error card + cached SQLite results.
  Widget _buildOfflineOrTimeoutState(
    BuildContext context,
    CatalogState catalog, {
    List<Book>? booksOverride,
    String? errorMessageOverride,
  }) {
    final p = context.palette;
    final cachedBooks = booksOverride ?? catalog.results;
    final detailMessage = errorMessageOverride ??
        catalog.errorMessage ??
        'Batas tunggu terlampaui. Hasil di bawah diambil dari penyimpanan perangkat.';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        // Error card with pink border
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: AppColors.dangerBorder, width: 1.1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.danger,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          catalog.status == SearchViewStatus.error
                              ? 'Pencarian gagal dimuat.'
                              : 'Open Library tidak terjangkau.',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          detailMessage,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: p.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const Key('btn_retry_search'),
                  onPressed: () => context.read<CatalogState>().retrySearch(),
                  child: const Text('Coba lagi'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        if (cachedBooks.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${cachedBooks.length} hasil tersimpan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: p.nilaSoft,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.schedule_rounded, size: 14, color: p.inkMuted),
                    const SizedBox(width: 5),
                    Text(
                      'Diambil ${_formatRelativeTime(catalog.cacheTimestamp)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: p.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final book in cachedBooks) ...[
            _SearchBookRowCard(
              book: book,
              offlineMode: true,
              onTap: () => _openDetail(book),
            ),
            const SizedBox(height: 12),
          ],
        ],

        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.nilaSoft,
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          child: Text(
            'Rak dan ulasan tetap bisa dibuka dan diubah. Perubahan disimpan di perangkat lalu dikirim ke Firestore saat koneksi kembali.',
            style: TextStyle(fontSize: 13.5, height: 1.45, color: p.ink),
          ),
        ),
      ],
    );
  }

  /// Page 9: Loaded search results with summary bar, sticky tabs, + button,
  /// and pagination footer.
  Widget _buildLoadedState(
    BuildContext context,
    CatalogState catalog,
    bool isGrid,
  ) {
    final p = context.palette;
    final books = catalog.results;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${catalog.totalFound} buku ditemukan',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: p.nilaSoft,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.schedule_rounded, size: 14, color: p.inkMuted),
                    const SizedBox(width: 5),
                    Text(
                      catalog.fromCache
                          ? 'Tersimpan ${_formatRelativeTime(catalog.cacheTimestamp)}'
                          : 'Open Library',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: p.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: isGrid
              ? GridView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent:
                        162 + MediaQuery.textScalerOf(context).scale(82),
                  ),
                  itemCount: books.length,
                  itemBuilder: (context, index) => _SearchBookGridCard(
                    book: books[index],
                    onTap: () => _openDetail(books[index]),
                  ),
                )
              : ListView.separated(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  itemCount: books.length + (catalog.isLoadingMore ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index >= books.length) {
                      return Column(
                        children: [
                          _SkeletonBookCard(palette: p),
                          const SizedBox(height: 12),
                          Text(
                            'Memuat 20 hasil berikutnya',
                            style: AppTheme.meta(context),
                          ),
                        ],
                      );
                    }
                    return _SearchBookRowCard(
                      book: books[index],
                      onTap: () => _openDetail(books[index]),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Book row card wrapped in `Selector<ReadingListState, ReadingEntry?>` (Page 21)
/// so only the affected card rebuilds when shelf status changes.
class _SearchBookRowCard extends StatelessWidget {
  const _SearchBookRowCard({
    required this.book,
    required this.onTap,
    this.offlineMode = false,
  });

  final Book book;
  final VoidCallback onTap;
  final bool offlineMode;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Selector<ReadingListState, ReadingEntry?>(
      selector: (_, state) => state.findByBookId(book.docId),
      builder: (context, saved, _) {
        final authorLine = book.firstPublishYear != null
            ? '${book.author} · ${book.firstPublishYear}'
            : book.author;

        final metaParts = <String>[
          if (book.publisher != null && book.publisher!.isNotEmpty)
            book.publisher!,
          if (book.pageCount != null && book.pageCount! > 0)
            '${book.pageCount} halaman',
        ];

        return Material(
          color: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
            side: BorderSide(color: p.hairline, width: 1),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.card),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LanjutBacaBookCover(
                    title: book.title,
                    coverUrl: book.coverUrl,
                    status: saved?.status,
                    width: 60,
                    height: 84,
                    showCoverImage: !offlineMode,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          authorLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13.5, color: p.inkMuted),
                        ),
                        const SizedBox(height: 8),
                        if (saved != null)
                          StatusPill(status: saved.status, compact: true)
                        else if (offlineMode)
                          Text(
                            'Sampul belum diunduh',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: p.inkMuted,
                            ),
                          )
                        else if (metaParts.isNotEmpty)
                          Text(
                            metaParts.join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, color: p.inkMuted),
                          ),
                      ],
                    ),
                  ),
                  if (saved == null && !offlineMode) ...[
                    const SizedBox(width: 10),
                    Material(
                      color: p.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: p.hairline, width: 1),
                      ),
                      child: InkWell(
                        onTap: () => showMoveShelfSheet(
                          context,
                          book: book,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.add_rounded,
                            color: p.nila,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SearchBookGridCard extends StatelessWidget {
  const _SearchBookGridCard({
    required this.book,
    required this.onTap,
  });

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Selector<ReadingListState, ReadingEntry?>(
      selector: (_, state) => state.findByBookId(book.docId),
      builder: (context, saved, _) {
        return Material(
          color: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
            side: BorderSide(color: p.hairline, width: 1),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.card),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Center(
                      child: LanjutBacaBookCover(
                        title: book.title,
                        coverUrl: book.coverUrl,
                        status: saved?.status,
                        width: 82,
                        height: 116,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.inkMuted),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SkeletonBookCard extends StatelessWidget {
  const _SkeletonBookCard({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 60,
            height: 84,
            decoration: BoxDecoration(
              color: palette.skeleton,
              borderRadius: BorderRadius.circular(AppRadii.cover),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Container(
                  height: 14,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: palette.skeleton,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 12,
                  width: 160,
                  decoration: BoxDecoration(
                    color: palette.skeleton,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 11,
                  width: 110,
                  decoration: BoxDecoration(
                    color: palette.skeleton,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
