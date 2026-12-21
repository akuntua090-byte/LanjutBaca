import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reading_entry.dart';
import '../state/reading_list_state.dart';
import '../theme/app_theme.dart';
import '../widgets/book_cover.dart';
import '../widgets/lanjut_baca_illustrations.dart';
import '../widgets/move_shelf_sheet.dart';
import '../widgets/shelf_segment_bar.dart';
import '../widgets/status_pill.dart';
import 'book_detail_page.dart';

/// Page 13: Daftar bacaan with 3 shelf segments, sync status badge,
/// progress bars for "Sedang dibaca", realtime Firestore StreamBuilder,
/// and Page 2 dashed "Rak kosong" empty state.
class ReadingListPage extends StatelessWidget {
  const ReadingListPage({
    super.key,
    this.onOpenCatalog,
  });

  final VoidCallback? onOpenCatalog;

  void _showSortMenu(BuildContext context, ShelfSortMode current) {
    final p = context.palette;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.hairline,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Urutkan rak', style: AppTheme.sectionTitle(context)),
                const SizedBox(height: 12),
                for (final mode in ShelfSortMode.values)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      mode.label,
                      style: TextStyle(
                        fontWeight: mode == current
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: mode == current ? p.nila : p.ink,
                      ),
                    ),
                    trailing: mode == current
                        ? Icon(Icons.check_rounded, color: p.nila)
                        : null,
                    onTap: () {
                      context.read<ReadingListState>().setSortMode(mode);
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readingState = context.watch<ReadingListState>();
    final activeShelf = readingState.activeShelf;
    final entries = readingState.entriesForStatus(activeShelf);
    final remoteStream = readingState.watchRemoteStream();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Daftar bacaan',
                  style: AppTheme.pageTitle(context),
                ),
              ),
              HairlineIconButton(
                key: const Key('btn_sort_reading_list'),
                icon: Icons.filter_list_rounded,
                tooltip: 'Urutkan rak',
                onTap: () => _showSortMenu(context, readingState.sortMode),
              ),
            ],
          ),
        ),

        // Segmen rak (3 shelf pills)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ShelfSegmentBar(
            selected: activeShelf,
            onSelected: (shelf) =>
                context.read<ReadingListState>().setShelf(shelf),
          ),
        ),
        const SizedBox(height: 16),

        // Subheader: colored indicator + count | Tersinkron pill
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              StatusTabBar(status: activeShelf, width: 26, height: 6),
              const SizedBox(width: 10),
              Text(
                '${entries.length} buku',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: p.inkMuted,
                ),
              ),
              const Spacer(),
              _SyncStatusBadge(
                isSyncing: readingState.isSyncing,
                unsyncedCount: readingState.unsyncedCount,
                onTap: () async {
                  final state = context.read<ReadingListState>();
                  await state.syncPending();
                  if (!context.mounted) return;
                  final msg = state.syncStatusMessage;
                  if (msg != null && msg.isNotEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(msg)),
                    );
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Books list connected with StreamBuilder (realtime Firestore updates)
        Expanded(
          child: remoteStream == null
              ? _buildShelfList(context, activeShelf, entries)
              : StreamBuilder<List<ReadingEntry>>(
                  stream: remoteStream,
                  builder: (context, _) {
                    return _buildShelfList(context, activeShelf, entries);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildShelfList(
    BuildContext context,
    ReadingStatus activeShelf,
    List<ReadingEntry> entries,
  ) {
    final p = context.palette;

    if (entries.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: DashedBorderBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Belum ada buku di rak ini.',
                style: AppTheme.sectionTitle(context).copyWith(fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                'Cari judul di Katalog, lalu simpan ke ${activeShelf.label}.',
                style: AppTheme.body(context, color: p.inkMuted)
                    .copyWith(fontSize: 14.5),
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('btn_empty_open_catalog'),
                onPressed: onOpenCatalog,
                child: const Text('Buka Katalog'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final bookId = entries[index].bookId;
        return Selector<ReadingListState, ReadingEntry?>(
          selector: (_, state) => state.findByBookId(bookId),
          builder: (context, entry, _) {
            if (entry == null) return const SizedBox.shrink();
            return _ReadingShelfCard(entry: entry);
          },
        );
      },
    );
  }
}

class _SyncStatusBadge extends StatelessWidget {
  const _SyncStatusBadge({
    required this.isSyncing,
    required this.unsyncedCount,
    required this.onTap,
  });

  final bool isSyncing;
  final int unsyncedCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final synced = unsyncedCount == 0;
    final bg = synced
        ? AppColors.successBg
        : AppColors.tabYellow.withValues(alpha: 0.22);
    final fg = synced ? AppColors.successText : AppColors.tinta;

    return Material(
      key: const Key('btn_sync_reading_list'),
      color: bg,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: InkWell(
        onTap: isSyncing ? null : onTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSyncing)
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                )
              else
                Icon(
                  synced ? Icons.check_rounded : Icons.sync_rounded,
                  size: 14,
                  color: fg,
                ),
              const SizedBox(width: 5),
              Text(
                synced ? 'Tersinkron' : 'Sinkron ($unsyncedCount)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadingShelfCard extends StatelessWidget {
  const _ReadingShelfCard({required this.entry});

  final ReadingEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(color: p.hairline, width: 1),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => BookDetailPage(book: entry.toBook()),
            ),
          );
        },
        onLongPress: () => showMoveShelfSheet(
          context,
          book: entry.toBook(),
          currentStatus: entry.status,
        ),
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LanjutBacaBookCover(
                title: entry.title,
                coverUrl: entry.coverUrl,
                status: entry.status,
                width: 60,
                height: 84,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            entry.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                              color: p.ink,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => showMoveShelfSheet(
                            context,
                            book: entry.toBook(),
                            currentStatus: entry.status,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.only(left: 6, bottom: 4),
                            child: Icon(
                              Icons.more_horiz_rounded,
                              size: 20,
                              color: p.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      entry.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13.5, color: p.inkMuted),
                    ),
                    const SizedBox(height: 12),
                    if (entry.status == ReadingStatus.reading) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: entry.progressRatio > 0
                              ? entry.progressRatio
                              : 0.05,
                          minHeight: 5,
                          backgroundColor: p.skeleton,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.tabYellow,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Halaman ${entry.lastPage} dari ${entry.effectiveTotalPages}',
                        style: TextStyle(fontSize: 12, color: p.inkMuted),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          if (entry.firstPublishYear != null)
                            Text(
                              '${entry.firstPublishYear}',
                              style: TextStyle(fontSize: 12, color: p.inkMuted),
                            ),
                          if (entry.rating > 0) ...[
                            if (entry.firstPublishYear != null)
                              Text(
                                ' · ',
                                style: TextStyle(color: p.inkMuted),
                              ),
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: AppColors.tabYellow,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${entry.rating}/5',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.ink,
                              ),
                            ),
                          ],
                          if (entry.hasReview) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: p.nilaSoft,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.pill),
                              ),
                              child: Text(
                                entry.isShared ? 'Dibagikan' : 'Ada ulasan',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: p.nila,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
