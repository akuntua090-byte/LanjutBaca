import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../models/reading_entry.dart';
import '../state/reading_list_state.dart';
import '../theme/app_theme.dart';
import '../widgets/book_cover.dart';
import '../widgets/share_review_sheet.dart';

/// Page 16: "Ulasan saya" screen with 5 warm-amber star boxes, 1000-character
/// note editor, saved timestamp, and share-to-campus-catalog button.
class ReviewPage extends StatefulWidget {
  const ReviewPage({
    super.key,
    required this.book,
  });

  final Book book;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  final _notesController = TextEditingController();
  int _rating = 0;
  DateTime? _savedAt;
  bool _loaded = false;
  bool _saving = false;

  static const int _maxLength = 1000;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    final existing =
        context.read<ReadingListState>().findByBookId(widget.book.docId);
    if (existing != null) {
      _rating = existing.rating;
      _notesController.text = existing.review;
      if (existing.hasReview || existing.rating > 0) {
        _savedAt = existing.updatedAt;
      }
    }
    _loaded = true;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  String _formatClock(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return 'Disimpan $hh.$mm';
  }

  Future<void> _saveReview() async {
    setState(() => _saving = true);
    await context.read<ReadingListState>().updateReview(
          bookId: widget.book.docId,
          review: _notesController.text,
          rating: _rating,
          fallbackBook: widget.book,
        );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _savedAt = DateTime.now();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ulasan tersimpan di akunmu.')),
    );
  }

  Future<void> _openShareSheet() async {
    if (_notesController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tulis catatan ulasan dulu sebelum dibagikan.'),
        ),
      );
      return;
    }
    // Ensure local copy is saved first
    await context.read<ReadingListState>().updateReview(
          bookId: widget.book.docId,
          review: _notesController.text,
          rating: _rating,
          fallbackBook: widget.book,
        );
    if (!mounted) return;
    setState(() => _savedAt = DateTime.now());

    final sent = await showShareReviewSheet(
      context,
      book: widget.book,
      rating: _rating == 0 ? 4 : _rating,
      notes: _notesController.text,
    );

    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ulasan berhasil dibagikan.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final saved = context.select<ReadingListState, ReadingEntry?>(
      (s) => s.findByBookId(widget.book.docId),
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 20, 8),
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
                  Text(
                    'Ulasan saya',
                    style: AppTheme.sectionTitle(context).copyWith(fontSize: 20),
                  ),
                  const Spacer(),
                  Text(
                    _savedAt != null ? _formatClock(_savedAt!) : 'Draf baru',
                    style: AppTheme.meta(context).copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  // Book summary card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      border: Border.all(color: p.hairline),
                    ),
                    child: Row(
                      children: [
                        LanjutBacaBookCover(
                          title: widget.book.title,
                          coverUrl: widget.book.coverUrl,
                          status: saved?.status,
                          width: 48,
                          height: 66,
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
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.ink,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.book.firstPublishYear != null
                                    ? '${widget.book.author} · ${widget.book.firstPublishYear}'
                                    : widget.book.author,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: p.inkMuted,
                                ),
                              ),
                              if (saved?.isShared == true) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.successBg,
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.pill),
                                  ),
                                  child: const Text(
                                    'Dibagikan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.successText,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Rating question
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Seberapa bermanfaat buku ini buatmu?',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$_rating dari 5',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.inkMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (int i = 1; i <= 5; i++) ...[
                        if (i > 1) const SizedBox(width: 8),
                        Expanded(
                          child: _StarBoxButton(
                            key: Key('rating_$i'),
                            active: i <= _rating,
                            onTap: () => setState(() => _rating = i),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Notes label & editor
                  Text(
                    'Catatan',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('field_book_review'),
                    controller: _notesController,
                    maxLines: 10,
                    minLines: 8,
                    maxLength: _maxLength,
                    style: AppTheme.body(context),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText:
                          'Tulis bab paling kepakai buat tugas besar, rumus penting, atau catatan sebelum UAS...',
                      contentPadding: const EdgeInsets.all(16),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        borderSide: BorderSide(color: p.nilaBorder, width: 1.2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        borderSide: BorderSide(color: p.nila, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Tersimpan di akunmu, bisa dibuka di HP lain.',
                          style: AppTheme.meta(context),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _notesController,
                        builder: (context, value, _) {
                          final charCount = value.text.length;
                          return Text(
                            '$charCount / $_maxLength',
                            style: AppTheme.meta(context).copyWith(
                              color: charCount >= _maxLength
                                  ? AppColors.danger
                                  : p.inkMuted,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Bottom action bar: Simpan ulasan + Share icon
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      key: const Key('btn_save_review'),
                      onPressed: _saving ? null : _saveReview,
                      child: Text(_saving ? 'Menyimpan...' : 'Simpan ulasan'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 54,
                    height: 52,
                    child: OutlinedButton(
                      key: const Key('btn_share_review'),
                      onPressed: _saving ? null : _openShareSheet,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(52, 52),
                      ),
                      child: const Icon(Icons.file_upload_outlined, size: 22),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarBoxButton extends StatelessWidget {
  const _StarBoxButton({
    super.key,
    required this.active,
    required this.onTap,
  });

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: active
          ? (p.isDark
              ? AppColors.tabYellow.withValues(alpha: 0.2)
              : AppColors.starBg)
          : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: active
            ? BorderSide.none
            : BorderSide(color: p.hairline, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          height: 48,
          child: Center(
            child: Icon(
              active ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 24,
              color: active ? AppColors.tabYellow : p.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}
