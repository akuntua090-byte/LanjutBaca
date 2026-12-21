import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../models/reading_entry.dart';
import '../state/reading_list_state.dart';
import '../theme/app_theme.dart';
import '../widgets/book_cover.dart';
import '../widgets/move_shelf_sheet.dart';
import '../widgets/status_pill.dart';
import 'review_page.dart';

/// Page 12: Detail buku with dark Tinta hero header, 3-column metadata strip,
/// primary shelf button + edit review icon, progress updater, topics, and
/// personal review card.
class BookDetailPage extends StatefulWidget {
  const BookDetailPage({
    super.key,
    required this.book,
  });

  final Book book;

  @override
  State<BookDetailPage> createState() => _BookDetailPageState();
}

class _BookDetailPageState extends State<BookDetailPage> {
  bool _expandedDescription = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ReadingListState>().markBookOpened(widget.book.docId);
    });
  }

  Future<void> _openMoveSheet(ReadingEntry? saved) async {
    final result = await showMoveShelfSheet(
      context,
      book: widget.book,
      currentStatus: saved?.status,
    );
    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Disimpan ke rak ${result.label}.'),
        ),
      );
    }
  }

  void _openReview() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ReviewPage(book: widget.book),
      ),
    );
  }

  Future<void> _openProgressDialog(ReadingEntry entry) async {
    FocusScope.of(context).unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      builder: (_) => _ProgressBottomSheet(entry: entry),
    );
  }

  List<String> _deriveTopics() {
    if (widget.book.subjects.isNotEmpty) {
      return widget.book.subjects;
    }
    return const <String>['Referensi kuliah', 'Open Library', 'Akademik'];
  }

  String _buildDescription() {
    final parts = <String>[
      'Buku referensi "${widget.book.title}" karya ${widget.book.author}.',
      if (widget.book.firstPublishYear != null)
        'Pertama kali diterbitkan pada tahun ${widget.book.firstPublishYear}.',
      if (widget.book.publisher != null && widget.book.publisher!.isNotEmpty)
        'Diterbitkan oleh ${widget.book.publisher}.',
      'Simpan ke rak pribadimu untuk memantau kemajuan halaman dan mencatat ringkasan bab penting sebelum ujian.',
    ];
    return parts.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final saved = context.select<ReadingListState, ReadingEntry?>(
      (s) => s.findByBookId(widget.book.docId),
    );

    final pages = widget.book.pageCount ?? saved?.pageCount;
    final topics = _deriveTopics();
    final description = _buildDescription();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Dark Tinta Hero Header with rounded bottom corners
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                color: p.heroBg,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.chevron_left_rounded,
                              size: 30,
                              color: Colors.white,
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              color: Colors.white,
                            ),
                            onSelected: (action) async {
                              if (action == 'progress' && saved != null) {
                                await _openProgressDialog(saved);
                              } else if (action == 'remove' && saved != null) {
                                await context
                                    .read<ReadingListState>()
                                    .removeBook(saved.bookId);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Buku dihapus dari rak.'),
                                  ),
                                );
                              } else if (action == 'review') {
                                _openReview();
                              }
                            },
                            itemBuilder: (_) => [
                              if (saved != null)
                                const PopupMenuItem<String>(
                                  value: 'progress',
                                  child: Text('Catat halaman terakhir'),
                                ),
                              const PopupMenuItem<String>(
                                value: 'review',
                                child: Text('Tulis ulasan'),
                              ),
                              if (saved != null)
                                const PopupMenuItem<String>(
                                  value: 'remove',
                                  child: Text(
                                    'Hapus dari rak',
                                    style: TextStyle(color: AppColors.danger),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LanjutBacaBookCover(
                              title: widget.book.title,
                              coverUrl: widget.book.coverUrl,
                              status: saved?.status,
                              width: 96,
                              height: 136,
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.book.title,
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                      letterSpacing: -0.4,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    widget.book.author,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.4,
                                      color: Color(0xFFB5B0CC),
                                    ),
                                  ),
                                  if (saved != null) ...[
                                    const SizedBox(height: 14),
                                    StatusPill(status: saved.status),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Main Content
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.paddingOf(context).bottom + 36,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 3-Column Metadata Card
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(color: p.hairline),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _MetaColumn(
                            value: widget.book.firstPublishYear?.toString() ??
                                '—',
                            label: 'Terbit',
                          ),
                        ),
                        VerticalDivider(color: p.hairline, width: 1),
                        Expanded(
                          child: _MetaColumn(
                            value: pages != null ? '$pages' : '—',
                            label: 'Halaman',
                          ),
                        ),
                        VerticalDivider(color: p.hairline, width: 1),
                        Expanded(
                          child: _MetaColumn(
                            value: widget.book.isbn != null
                                ? widget.book.isbn!
                                    .substring(
                                      widget.book.isbn!.length > 4
                                          ? widget.book.isbn!.length - 4
                                          : 0,
                                    )
                                : 'OpenLib',
                            label: widget.book.isbn != null ? 'ISBN' : 'Sumber',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Primary Action Button + Pencil Review Button
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        key: const Key('btn_save_book'),
                        onPressed: () => _openMoveSheet(saved),
                        child: Text(
                          saved == null ? 'Simpan ke rak' : 'Pindahkan ke rak',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 54,
                      height: 52,
                      child: OutlinedButton(
                        key: const Key('btn_write_review'),
                        onPressed: _openReview,
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(52, 52),
                        ),
                        child: const Icon(Icons.edit_outlined, size: 22),
                      ),
                    ),
                  ],
                ),

                // Reading progress bar card when Sedang dibaca
                if (saved != null && saved.status == ReadingStatus.reading) ...[
                  const SizedBox(height: 18),
                  Container(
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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Kemajuan baca',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: p.ink,
                              ),
                            ),
                            InkWell(
                              onTap: () => _openProgressDialog(saved),
                              child: Text(
                                'Perbarui',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.nila,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: saved.progressRatio,
                            minHeight: 6,
                            backgroundColor: p.skeleton,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.tabYellow,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Halaman ${saved.lastPage} dari ${saved.effectiveTotalPages}',
                          style: TextStyle(fontSize: 12.5, color: p.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 22),

                // Tentang buku
                Text(
                  'Tentang buku',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  maxLines: _expandedDescription ? null : 3,
                  overflow: _expandedDescription
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                  style: AppTheme.body(context, color: p.inkMuted),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    onTap: () => setState(
                      () => _expandedDescription = !_expandedDescription,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        _expandedDescription ? 'Tutup' : 'Selengkapnya',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.nila,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Topik
                Text(
                  'Topik',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: topics
                      .map((topic) => SoftPillChip(label: topic))
                      .toList(),
                ),

                const SizedBox(height: 22),

                // Ulasan saya card
                Container(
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
                          Text(
                            'Ulasan saya',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                          if (saved?.isShared == true) ...[
                            const SizedBox(width: 8),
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
                          const Spacer(),
                          InkWell(
                            key: const Key('btn_edit_review_link'),
                            onTap: _openReview,
                            child: Text(
                              saved?.hasReview == true ? 'Ubah' : 'Tulis',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: p.nila,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (saved != null && saved.rating > 0) ...[
                        Row(
                          children: List.generate(
                            5,
                            (i) => Icon(
                              i < saved.rating
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 18,
                              color: i < saved.rating
                                  ? AppColors.tabYellow
                                  : p.hairline,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Text(
                        saved?.hasReview == true
                            ? saved!.review
                            : 'Belum ada catatan pribadi untuk buku ini. Ketuk Tulis untuk menyimpan ringkasan bab penting.',
                        style: AppTheme.body(context, color: p.inkMuted)
                            .copyWith(fontSize: 14.5),
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaColumn extends StatelessWidget {
  const _MetaColumn({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 12.5, color: p.inkMuted),
        ),
      ],
    );
  }
}

class _ProgressBottomSheet extends StatefulWidget {
  const _ProgressBottomSheet({required this.entry});

  final ReadingEntry entry;

  @override
  State<_ProgressBottomSheet> createState() => _ProgressBottomSheetState();
}

class _ProgressBottomSheetState extends State<_ProgressBottomSheet> {
  late final int _total;
  late double _current;
  late final TextEditingController _pageController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _total = widget.entry.effectiveTotalPages;
    _current = widget.entry.lastPage.toDouble().clamp(0, _total.toDouble());
    _pageController = TextEditingController(text: '${_current.round()}');
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    await context
        .read<ReadingListState>()
        .updateProgress(widget.entry.bookId, _current.round());
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          16,
          24,
          MediaQuery.viewInsetsOf(context).bottom + 24,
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
              'Catat halaman terakhir',
              style: AppTheme.sectionTitle(context),
            ),
            const SizedBox(height: 6),
            Text(
              'Halaman ${_current.round()} dari $_total',
              style: TextStyle(fontSize: 14, color: p.inkMuted),
            ),
            const SizedBox(height: 12),
            Slider(
              value: _current,
              min: 0,
              max: _total.toDouble(),
              activeColor: AppColors.tabYellow,
              inactiveColor: p.skeleton,
              onChanged: (v) {
                setState(() {
                  _current = v;
                  _pageController.text = '${v.round()}';
                });
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _pageController,
              keyboardType: TextInputType.number,
              onChanged: (val) {
                final parsed = int.tryParse(val);
                if (parsed != null) {
                  setState(() {
                    _current = parsed.clamp(0, _total).toDouble();
                  });
                }
              },
              decoration: InputDecoration(
                labelText: 'Nomor halaman (maks $_total)',
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Menyimpan...' : 'Simpan kemajuan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
