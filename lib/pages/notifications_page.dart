import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_notification.dart';
import '../models/reading_entry.dart';
import '../state/auth_state.dart';
import '../state/reading_list_state.dart';
import '../theme/app_theme.dart';
import '../widgets/book_cover.dart';
import 'book_detail_page.dart';
import 'settings_page.dart';

/// Page 15: Notifikasi screen showing unread 7-day reading reminders,
/// shared review confirmations, and FCM notification settings footer.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  bool _markedRemindersRead = false;

  String _formatTimestamp(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (diff.inDays == 1) return 'Kemarin, $hh.$mm';
    return '${diff.inDays} hari lalu, $hh.$mm';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final auth = context.watch<AuthState>();
    final reading = context.watch<ReadingListState>();

    final staleBooks = reading.staleReadingBooks();
    final reminderItems = staleBooks
        .map(
          (entry) => AppNotification(
            id: 'stale_${entry.bookId}',
            title: '${entry.title} belum kamu buka 7 hari.',
            body:
                'Terakhir di halaman ${entry.lastPage}. Lanjut dari situ?',
            createdAt: entry.lastOpenedAt ?? entry.updatedAt,
            type: AppNotificationType.readingReminder,
            isRead: _markedRemindersRead,
            bookId: entry.bookId,
            bookTitle: entry.title,
            coverUrl: entry.coverUrl,
          ),
        )
        .toList();

    final allItems = <AppNotification>[
      ...auth.notifications,
      ...reminderItems,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final unread = allItems.where((n) => !n.isRead).toList();
    final read = allItems.where((n) => n.isRead).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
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
                    'Notifikasi',
                    style: AppTheme.sectionTitle(context).copyWith(fontSize: 20),
                  ),
                  const Spacer(),
                  if (unread.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        context.read<AuthState>().markAllNotificationsRead();
                        setState(() => _markedRemindersRead = true);
                      },
                      child: const Text('Tandai dibaca'),
                    ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                children: [
                  if (allItems.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(color: p.hairline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Belum ada pengingat baru.',
                            style: AppTheme.sectionTitle(context)
                                .copyWith(fontSize: 17),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Kalau ada buku di rak Sedang dibaca yang tidak dibuka selama 7 hari, pengingat akan muncul di sini.',
                            style: AppTheme.body(context, color: p.inkMuted)
                                .copyWith(fontSize: 14),
                          ),
                        ],
                      ),
                    ),

                  if (unread.isNotEmpty) ...[
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: p.nila,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${unread.length} belum dibaca',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final item in unread) ...[
                      _NotificationCard(
                        item: item,
                        timeText: _formatTimestamp(item.createdAt),
                        onTap: () => _handleTap(context, item, reading),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 10),
                  ],

                  if (read.isNotEmpty) ...[
                    Text(
                      'Minggu ini',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: p.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final item in read) ...[
                      _NotificationCard(
                        item: item,
                        timeText: _formatTimestamp(item.createdAt),
                        onTap: () => _handleTap(context, item, reading),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ],
              ),
            ),

            // Bottom FCM footer banner
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(color: p.hairline),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pengingat dikirim lewat Firebase Cloud Messaging.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: p.inkMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const SettingsPage(),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Text(
                          'Atur',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.nila,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleTap(
    BuildContext context,
    AppNotification item,
    ReadingListState reading,
  ) {
    if (item.bookId == null) return;
    final entry = reading.findByBookId(item.bookId!);
    if (entry == null) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BookDetailPage(book: entry.toBook()),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.timeText,
    required this.onTap,
  });

  final AppNotification item;
  final String timeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isUnread = !item.isRead;

    return Material(
      color: isUnread ? p.nilaSoft : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(
          color: isUnread ? p.nilaBorder : p.hairline,
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.type == AppNotificationType.reviewShared)
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.successText,
                    size: 22,
                  ),
                )
              else
                LanjutBacaBookCover(
                  title: item.bookTitle ?? item.title,
                  coverUrl: item.coverUrl,
                  status: ReadingStatus.reading,
                  width: 44,
                  height: 62,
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
                            item.title,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                              color: p.ink,
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 5),
                            decoration: BoxDecoration(
                              color: p.nila,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.body,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: p.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      timeText,
                      style: AppTheme.meta(context),
                    ),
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
