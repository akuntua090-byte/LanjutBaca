import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reading_entry.dart';
import '../state/auth_state.dart';
import '../state/catalog_state.dart';
import '../state/reading_list_state.dart';
import '../theme/app_theme.dart';
import '../widgets/status_pill.dart';
import 'settings_page.dart';

/// Page 18: Profil tab with dark Tinta hero card, 3-shelf summary,
/// monthly finished books bar chart, and Settings / History / Sign Out card.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    this.onOpenReadingShelf,
  });

  final ValueChanged<ReadingStatus>? onOpenReadingShelf;

  static const _monthNames = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  void _openSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final user = context.select<AuthState, dynamic>((s) => s.user);
    final historyCount = context.select<CatalogState, int>(
      (s) => s.searchHistory.length,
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

    final nowYear = DateTime.now().year;
    final monthly = context.select<ReadingListState, List<int>>(
      (s) => s.finishedCountsByMonth(nowYear),
    );

    final maxMonthly = monthly.fold<int>(0, math.max);
    int peakMonthIndex = DateTime.now().month - 1;
    if (maxMonthly > 0) {
      peakMonthIndex = monthly.indexOf(maxMonthly);
    }

    final fullName = (user?.fullName as String?) ?? 'Pembaca';
    final email = (user?.email as String?) ?? 'akun@lanjutbaca.app';
    final initials = (user?.initials as String?) ?? 'LB';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        // Header row
        Row(
          children: [
            Expanded(
              child: Text('Profil', style: AppTheme.pageTitle(context)),
            ),
            HairlineIconButton(
              key: const Key('btn_open_settings'),
              icon: Icons.settings_outlined,
              tooltip: 'Pengaturan',
              onTap: () => _openSettings(context),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Dark Hero Profile Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: p.heroBg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: p.nila,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFD6D2E8),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Pembaca · LanjutBaca',
                      style: TextStyle(
                        color: Color(0xFF9C97B8),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Rak kamu
        Text(
          'Rak kamu',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ProfileShelfCard(
                  status: ReadingStatus.wantToRead,
                  count: wantCount,
                  onTap: () =>
                      onOpenReadingShelf?.call(ReadingStatus.wantToRead),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ProfileShelfCard(
                  status: ReadingStatus.reading,
                  count: readingCount,
                  onTap: () => onOpenReadingShelf?.call(ReadingStatus.reading),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ProfileShelfCard(
                  status: ReadingStatus.finished,
                  count: finishedCount,
                  onTap: () => onOpenReadingShelf?.call(ReadingStatus.finished),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Buku selesai per bulan bar chart card
        Container(
          padding: const EdgeInsets.all(18),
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
                    'Buku selesai per bulan',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    '$nowYear',
                    style: TextStyle(fontSize: 13, color: p.inkMuted),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 76,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(12, (idx) {
                    final value = monthly[idx];
                    final ratio = maxMonthly > 0
                        ? (value / maxMonthly).clamp(0.14, 1.0)
                        : (idx == peakMonthIndex ? 0.28 : 0.14);
                    final isHighlight =
                        (maxMonthly > 0 && value == maxMonthly) ||
                            idx == DateTime.now().month - 1;

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: FractionallySizedBox(
                          heightFactor: ratio,
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            decoration: BoxDecoration(
                              color: isHighlight && value > 0
                                  ? AppColors.tabGreen
                                  : (p.isDark
                                      ? p.hairline
                                      : const Color(0xFFDBD6EC)),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                maxMonthly > 0
                    ? '${_monthNames[peakMonthIndex]} jadi bulan terbanyak: $maxMonthly buku.'
                    : 'Tandai buku selesai dibaca untuk melihat grafik bacaanmu.',
                style: TextStyle(fontSize: 12.5, color: p.inkMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Menu Card
        Material(
          color: p.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
            side: BorderSide(color: p.hairline, width: 1),
          ),
          child: Column(
            children: [
              ListTile(
                key: const Key('tile_settings'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 4,
                ),
                title: Text(
                  'Pengaturan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: p.inkMuted,
                ),
                onTap: () => _openSettings(context),
              ),
              Divider(color: p.hairline, height: 1, indent: 18, endIndent: 18),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 4,
                ),
                title: Text(
                  'Riwayat pencarian',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$historyCount kata kunci',
                      style: TextStyle(fontSize: 13.5, color: p.inkMuted),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right_rounded, color: p.inkMuted),
                  ],
                ),
                onTap: () => _openSettings(context),
              ),
              Divider(color: p.hairline, height: 1, indent: 18, endIndent: 18),
              ListTile(
                key: const Key('btn_sign_out'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 4,
                ),
                title: const Text(
                  'Keluar',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
                trailing: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.danger,
                  size: 20,
                ),
                onTap: () => context.read<AuthState>().signOut(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileShelfCard extends StatelessWidget {
  const _ProfileShelfCard({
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
