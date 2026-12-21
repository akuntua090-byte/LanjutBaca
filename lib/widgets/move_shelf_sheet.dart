import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../models/reading_entry.dart';
import '../state/reading_list_state.dart';
import '../theme/app_theme.dart';
import 'book_cover.dart';
import 'status_pill.dart';

/// Page 14: "Pindahkan ke rak" (or "Simpan ke rak") bottom sheet.
Future<ReadingStatus?> showMoveShelfSheet(
  BuildContext context, {
  required Book book,
  ReadingStatus? currentStatus,
}) {
  return showModalBottomSheet<ReadingStatus>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadii.sheet),
      ),
    ),
    builder: (_) => MoveShelfSheet(
      book: book,
      currentStatus: currentStatus,
    ),
  );
}

class MoveShelfSheet extends StatefulWidget {
  const MoveShelfSheet({
    super.key,
    required this.book,
    this.currentStatus,
  });

  final Book book;
  final ReadingStatus? currentStatus;

  @override
  State<MoveShelfSheet> createState() => _MoveShelfSheetState();
}

class _MoveShelfSheetState extends State<MoveShelfSheet> {
  late ReadingStatus _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentStatus ?? ReadingStatus.wantToRead;
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    final readingState = context.read<ReadingListState>();
    if (widget.currentStatus == null) {
      await readingState.saveBook(book: widget.book, status: _selected);
    } else {
      await readingState.updateStatus(widget.book.docId, _selected);
    }
    if (!mounted) return;
    Navigator.pop(context, _selected);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final readingState = context.read<ReadingListState>();
    final isMoving = widget.currentStatus != null;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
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
            const SizedBox(height: 18),
            Text(
              isMoving ? 'Pindahkan ke rak' : 'Simpan ke rak',
              style: AppTheme.sectionTitle(context).copyWith(fontSize: 20),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                LanjutBacaBookCover(
                  title: widget.book.title,
                  coverUrl: widget.book.coverUrl,
                  width: 44,
                  height: 60,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.book.firstPublishYear != null
                            ? '${widget.book.author} · ${widget.book.firstPublishYear}'
                            : widget.book.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: p.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            for (final status in ReadingStatus.values) ...[
              _ShelfOptionCard(
                status: status,
                count: readingState.countByStatus(status),
                isCurrent: widget.currentStatus == status,
                isSelected: _selected == status,
                onTap: () => setState(() => _selected = status),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('btn_confirm_move_shelf'),
                onPressed: _saving ? null : _confirm,
                child: Text(isMoving ? 'Pindahkan' : 'Simpan ke rak'),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                style: TextButton.styleFrom(foregroundColor: p.inkMuted),
                child: const Text('Batal'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShelfOptionCard extends StatelessWidget {
  const _ShelfOptionCard({
    required this.status,
    required this.count,
    required this.isCurrent,
    required this.isSelected,
    required this.onTap,
  });

  final ReadingStatus status;
  final int count;
  final bool isCurrent;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final subtitle = isCurrent
        ? 'Rak sekarang · $count buku'
        : '$count buku di rak ini';

    return Material(
      key: Key('status_${status.value}'),
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(
          color: isSelected ? p.nila : p.hairline,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              StatusTabBar(status: status, width: 28, height: 11),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12.5, color: p.inkMuted),
                    ),
                  ],
                ),
              ),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? p.nila : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? p.nila : p.hairline,
                    width: 1.6,
                  ),
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
