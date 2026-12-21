import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../state/auth_state.dart';
import '../state/reading_list_state.dart';
import '../theme/app_theme.dart';

/// Page 17: "Bagikan ke katalog kampus" bottom sheet sending POST to
/// jsonplaceholder.typicode.com/posts with loading/disabled button state,
/// anonymity toggle, and error retry without deleting local review.
Future<bool?> showShareReviewSheet(
  BuildContext context, {
  required Book book,
  required int rating,
  required String notes,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadii.sheet),
      ),
    ),
    builder: (_) => ShareReviewSheet(
      book: book,
      rating: rating,
      notes: notes,
    ),
  );
}

class ShareReviewSheet extends StatefulWidget {
  const ShareReviewSheet({
    super.key,
    required this.book,
    required this.rating,
    required this.notes,
  });

  final Book book;
  final int rating;
  final String notes;

  @override
  State<ShareReviewSheet> createState() => _ShareReviewSheetState();
}

class _ShareReviewSheetState extends State<ShareReviewSheet> {
  bool _showMyName = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ReadingListState>().clearShareError();
    });
  }

  Future<void> _send() async {
    final auth = context.read<AuthState>();
    final reading = context.read<ReadingListState>();
    final authorName = _showMyName
        ? (auth.user?.fullName ?? 'Mahasiswa')
        : 'Anonim';

    final response = await reading.shareReviewToCampus(
      book: widget.book,
      rating: widget.rating == 0 ? 5 : widget.rating,
      notes: widget.notes,
      authorName: authorName,
    );

    if (!mounted) return;
    if (response != null) {
      auth.addReviewSharedNotification(widget.book.title);
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isSending = context.select<ReadingListState, bool>(
      (s) => s.isSharingReview,
    );
    final error = context.select<ReadingListState, String?>(
      (s) => s.shareReviewError,
    );

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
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
              'Bagikan ulasan buku',
              style: AppTheme.sectionTitle(context).copyWith(fontSize: 20),
            ),
            const SizedBox(height: 6),
            Text(
              'Pembaca lain bisa melihat ulasan ini di LanjutBaca. Salinan di perangkatmu tetap tersimpan.',
              style: AppTheme.body(context, color: p.inkMuted)
                  .copyWith(fontSize: 14),
            ),
            const SizedBox(height: 18),

            // Review preview card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: p.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(
                          5,
                          (i) => Icon(
                            i < widget.rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 16,
                            color: i < widget.rating
                                ? AppColors.tabYellow
                                : p.hairline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.notes.trim().isEmpty
                        ? 'Rekomendasi buku referensi kuliah.'
                        : widget.notes.trim(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: p.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Show name toggle card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: p.hairline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tampilkan nama saya',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Kalau dimatikan, ulasan tampil sebagai Anonim.',
                          style: TextStyle(fontSize: 12.5, color: p.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _showMyName,
                    onChanged: isSending
                        ? null
                        : (v) => setState(() => _showMyName = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Dark endpoint simulation info box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.tinta,
                borderRadius: BorderRadius.circular(AppRadii.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.tabYellow,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'POST',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.tinta,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'jsonplaceholder.typicode.com/posts',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontFamilyFallback: ['Roboto Mono', 'Courier'],
                            fontSize: 12,
                            color: Color(0xFFE6E3F5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Endpoint simulasi berbagi ulasan. Gagal kirim tidak menghapus ulasan di perangkat.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: Color(0xFFA9A4C4),
                    ),
                  ),
                ],
              ),
            ),

            if (error != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.dangerBorder),
                ),
                child: Text(
                  error,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.danger,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('btn_send_review_post'),
                onPressed: isSending ? null : _send,
                child: Text(
                  isSending
                      ? 'Mengirim...'
                      : (error != null ? 'Coba lagi' : 'Kirim ulasan'),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: isSending ? null : () => Navigator.pop(context),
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
