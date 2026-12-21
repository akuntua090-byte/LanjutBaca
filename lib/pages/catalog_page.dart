import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../models/reading_entry.dart';
import '../state/auth_state.dart';
import '../state/catalog_state.dart';
import '../state/preferences_state.dart';
import '../state/reading_list_state.dart';
import '../theme/app_theme.dart';
import '../widgets/book_cover.dart';
import '../widgets/status_pill.dart';
import 'book_detail_page.dart';
import 'notifications_page.dart';
import 'search_results_page.dart';

/// Page 8: Katalog home screen with greeting, Open Library search bar,
/// recent search chips, "Lanjut baca" horizontal shelf, and "Rakmu hari ini".
class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    this.onOpenReadingShelf,
    this.onOpenProfile,
  });

  final ValueChanged<ReadingStatus>? onOpenReadingShelf;
  final VoidCallback? onOpenProfile;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _searchController = TextEditingController();

  static const _starterQueries = <String>[
    'algoritma',
    'basis data',
    'statistika',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openSearch([String? query]) {
    final catalog = context.read<CatalogState>();
    final typed = (query ?? _searchController.text).trim();
    final effectiveQuery =
        typed.isNotEmpty ? typed : catalog.currentQuery;

    if (typed.isNotEmpty) {
      catalog.search(typed);
    } else if (catalog.status == SearchViewStatus.idle ||
        catalog.status == SearchViewStatus.offline ||
        catalog.status == SearchViewStatus.timeout ||
        catalog.status == SearchViewStatus.error ||
        catalog.searchFuture == null) {
      catalog.search(effectiveQuery, forceRefresh: true);
    }

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SearchResultsPage(initialQuery: effectiveQuery),
      ),
    );
  }

  void _openDetail(Book book) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BookDetailPage(book: book),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final user = context.select<AuthState, dynamic>((s) => s.user);
    final unreadCount = context.select<AuthState, int>(
      (s) => s.unreadNotificationCount,
    );
    final staleCount = context.select<ReadingListState, int>(
      (s) => s.staleReadingBooks().length,
    );
    final saveHistory = context.select<PreferencesState, bool>(
      (s) => s.saveSearchHistory,
    );
    final searchHistory = context.select<CatalogState, List<String>>(
      (s) => s.searchHistory,
    );
    final catalogBooks = context.select<CatalogState, List<Book>>(
      (s) => s.results,
    );
    final currentlyReading = context.select<ReadingListState, List<ReadingEntry>>(
      (s) => s.currentlyReading,
    );

    final wantCount = context.select<ReadingListState, int>(
      (s) => s.countByStatus(ReadingStatus.wantToRead),
    );
    final readingCount = context.select<ReadingListState, int>(
      (s) => s.countByStatus(ReadingStatus.reading),
    );
    final finishedCount = context.select<ReadingListState, int>(
      (s) => s.countByStatus(ReadingStatus.finished),
    );

    final firstName = (user?.firstName as String?) ?? 'Pembaca';
    final initials = (user?.initials as String?) ?? 'LB';
    final subtitleText = (user?.email as String?)?.isNotEmpty == true
        ? user!.email as String
        : 'LanjutBaca';

    final chips = saveHistory && searchHistory.isNotEmpty
        ? searchHistory.take(6).toList()
        : _starterQueries;
    final textScaler = MediaQuery.textScalerOf(context);
    final continueShelfHeight = 170 + textScaler.scale(60);
    final highlightShelfHeight = 166 + textScaler.scale(62);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        // Top Greeting Row
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subtitleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.meta(context).copyWith(fontSize: 12.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Halo, $firstName',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Material(
              key: const Key('btn_open_notifications'),
              color: p.surface,
              shape: CircleBorder(
                side: BorderSide(color: p.hairline, width: 1),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const NotificationsPage(),
                    ),
                  );
                },
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 22,
                        color: p.ink,
                      ),
                      if (unreadCount > 0 || staleCount > 0)
                        Positioned(
                          top: 10,
                          right: 11,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.tabPink,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Material(
              key: const Key('btn_avatar_profile'),
              color: p.heroBg,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onOpenProfile,
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: Center(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // Big Display Headline
        Text(
          'Mau baca apa\nminggu ini?',
          style: AppTheme.displayHeadline(context),
        ),
        const SizedBox(height: 20),

        // Search Input Bar (Open Library)
        Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: p.hairline, width: 1),
          ),
          child: Row(
            children: [
              const SizedBox(width: 14),
              Icon(Icons.search_rounded, size: 22, color: p.inkMuted),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  key: const Key('field_catalog_search'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) => _openSearch(value),
                  decoration: InputDecoration(
                    hintText: 'Judul, penulis, atau ISBN',
                    hintStyle: TextStyle(fontSize: 14.5, color: p.inkMuted),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Material(
                  color: p.nilaSoft,
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    key: const Key('btn_catalog_search'),
                    onTap: () => _openSearch(),
                    borderRadius: BorderRadius.circular(11),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Text(
                        'Cari',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.nila,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Terakhir dicari
        Text(
          saveHistory && searchHistory.isNotEmpty
              ? 'Terakhir dicari'
              : 'Topik populer',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: chips
              .map(
                (term) => SoftPillChip(
                  label: term,
                  onTap: () => _openSearch(term),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 24),

        // Lanjut baca (or Rekomendasi Katalog when Sedang dibaca is empty)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              currentlyReading.isNotEmpty ? 'Lanjut baca' : 'Referensi pilihan',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
            InkWell(
              onTap: () {
                if (currentlyReading.isNotEmpty) {
                  widget.onOpenReadingShelf?.call(ReadingStatus.reading);
                } else {
                  _openSearch(
                    context.read<CatalogState>().currentQuery,
                  );
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Text(
                  currentlyReading.isNotEmpty ? 'Lihat rak' : 'Lihat semua',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: p.nila,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (currentlyReading.isNotEmpty)
          SizedBox(
            height: continueShelfHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: currentlyReading.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final entry = currentlyReading[index];
                return _ContinueReadingCard(
                  entry: entry,
                  onTap: () => _openDetail(entry.toBook()),
                );
              },
            ),
          )
        else if (catalogBooks.isNotEmpty)
          SizedBox(
            height: highlightShelfHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: catalogBooks.take(6).length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final book = catalogBooks[index];
                return _CatalogHighlightCard(
                  book: book,
                  onTap: () => _openDetail(book),
                );
              },
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: p.hairline),
            ),
            child: Row(
              children: [
                Icon(Icons.menu_book_rounded, color: p.nila),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Cari judul kuliah di kolom atas untuk mulai mengisi rakmu.',
                    style: TextStyle(fontSize: 13.5, color: p.inkMuted),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 24),

        // Rakmu hari ini
        Text(
          'Rakmu hari ini',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ShelfSummaryCard(
                  status: ReadingStatus.wantToRead,
                  count: wantCount,
                  onTap: () =>
                      widget.onOpenReadingShelf?.call(ReadingStatus.wantToRead),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ShelfSummaryCard(
                  status: ReadingStatus.reading,
                  count: readingCount,
                  onTap: () =>
                      widget.onOpenReadingShelf?.call(ReadingStatus.reading),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ShelfSummaryCard(
                  status: ReadingStatus.finished,
                  count: finishedCount,
                  onTap: () =>
                      widget.onOpenReadingShelf?.call(ReadingStatus.finished),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({
    required this.entry,
    required this.onTap,
  });

  final ReadingEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ratio = entry.progressRatio > 0 ? entry.progressRatio : 0.15;

    return SizedBox(
      width: 112,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LanjutBacaBookCover(
              title: entry.title,
              coverUrl: entry.coverUrl,
              status: ReadingStatus.reading,
              width: 104,
              height: 148,
            ),
            const SizedBox(height: 10),
            Text(
              entry.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.25,
                color: p.ink,
              ),
            ),
            const Spacer(),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 4,
                backgroundColor: p.skeleton,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.tabYellow,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogHighlightCard extends StatelessWidget {
  const _CatalogHighlightCard({
    required this.book,
    required this.onTap,
  });

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Selector<ReadingListState, ReadingStatus?>(
      selector: (_, state) => state.findByBookId(book.docId)?.status,
      builder: (context, status, _) {
        return SizedBox(
          width: 112,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LanjutBacaBookCover(
                  title: book.title,
                  coverUrl: book.coverUrl,
                  status: status,
                  width: 104,
                  height: 148,
                ),
                const SizedBox(height: 10),
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: p.inkMuted),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ShelfSummaryCard extends StatelessWidget {
  const _ShelfSummaryCard({
    required this.status,
    required this.count,
    required this.onTap,
  });

  final ReadingStatus status;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      key: Key('home_shelf_${status.value}'),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusTabBar(status: status, width: 26, height: 6),
                  const SizedBox(height: 12),
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                status.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  height: 1.25,
                  color: p.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
