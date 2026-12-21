import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';
import '../state/catalog_state.dart';
import '../state/preferences_state.dart';
import '../theme/app_theme.dart';
import '../widgets/shelf_segment_bar.dart';

/// Page 19: Pengaturan screen with Tampilan (Tata letak, Tema, Ukuran teks),
/// Pencarian (Simpan & Hapus riwayat), Notifikasi (Izin & Pengingat + FCM token),
/// and Penyimpanan di perangkat (Cache progress bar & Bersihkan).
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final prefs = context.watch<PreferencesState>();
    final catalog = context.watch<CatalogState>();
    final auth = context.watch<AuthState>();

    final permissionGranted =
        auth.permissionGranted || prefs.notificationPermissionGranted;
    final cacheMb = catalog.cacheStats.estimatedSizeMb;
    final cacheRatio = (cacheMb / 40.0).clamp(0.0, 1.0);
    final cacheMbText = cacheMb.toStringAsFixed(1).replaceAll('.', ',');

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 20, 6),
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
                    'Pengaturan',
                    style: AppTheme.sectionTitle(context).copyWith(fontSize: 20),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                children: [
                  // Tampilan
                  Text(
                    'Tampilan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 14),

                  Text(
                    'Tata letak katalog',
                    style: TextStyle(fontSize: 13.5, color: p.inkMuted),
                  ),
                  const SizedBox(height: 8),
                  OptionSegmentBar<bool>(
                    value: prefs.isGridView,
                    options: const [
                      SegmentOption(
                        value: true,
                        label: 'Petak',
                        key: Key('setting_layout_grid'),
                      ),
                      SegmentOption(
                        value: false,
                        label: 'Daftar',
                        key: Key('setting_layout_list'),
                      ),
                    ],
                    onChanged: (grid) {
                      context.read<PreferencesState>().setGridView(grid);
                      context.read<CatalogState>().setGridView(grid);
                    },
                  ),
                  const SizedBox(height: 18),

                  Text(
                    'Tema',
                    style: TextStyle(fontSize: 13.5, color: p.inkMuted),
                  ),
                  const SizedBox(height: 8),
                  OptionSegmentBar<AppThemeChoice>(
                    value: prefs.themeChoice,
                    options: AppThemeChoice.values
                        .map(
                          (c) => SegmentOption<AppThemeChoice>(
                            value: c,
                            label: c.label,
                            key: Key('setting_theme_${c.value}'),
                          ),
                        )
                        .toList(),
                    onChanged: (choice) =>
                        context.read<PreferencesState>().setThemeChoice(choice),
                  ),
                  const SizedBox(height: 18),

                  Text(
                    'Ukuran teks',
                    style: TextStyle(fontSize: 13.5, color: p.inkMuted),
                  ),
                  const SizedBox(height: 8),
                  OptionSegmentBar<AppTextSizeChoice>(
                    value: prefs.textSizeChoice,
                    options: AppTextSizeChoice.values
                        .map(
                          (c) => SegmentOption<AppTextSizeChoice>(
                            value: c,
                            label: c.label,
                            key: Key('setting_text_${c.value}'),
                          ),
                        )
                        .toList(),
                    onChanged: (choice) => context
                        .read<PreferencesState>()
                        .setTextSizeChoice(choice),
                  ),

                  const SizedBox(height: 26),

                  // Pencarian
                  Text(
                    'Pencarian',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Material(
                    color: p.surface,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      side: BorderSide(color: p.hairline),
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Simpan riwayat pencarian',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Muncul sebagai keping di Katalog.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: p.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: prefs.saveSearchHistory,
                                onChanged: (v) {
                                  context
                                      .read<PreferencesState>()
                                      .setSaveSearchHistory(v);
                                  context
                                      .read<CatalogState>()
                                      .syncSaveHistoryPreference(v);
                                },
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          color: p.hairline,
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                        ),
                        InkWell(
                          key: const Key('btn_clear_search_history'),
                          onTap: catalog.searchHistory.isEmpty
                              ? null
                              : () async {
                                  await context
                                      .read<CatalogState>()
                                      .clearHistory();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Riwayat pencarian dibersihkan.',
                                      ),
                                    ),
                                  );
                                },
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(AppRadii.card),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 15,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Hapus riwayat pencarian',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: p.ink,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${catalog.searchHistory.length} kata kunci',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: catalog.searchHistory.isEmpty
                                        ? p.inkMuted
                                        : AppColors.danger,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),

                  // Notifikasi
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Notifikasi',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: permissionGranted
                              ? AppColors.successBg
                              : p.nilaSoft,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          permissionGranted
                              ? 'Izin diberikan'
                              : 'Belum diizinkan',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: permissionGranted
                                ? AppColors.successText
                                : p.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Material(
                    color: p.surface,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      side: BorderSide(color: p.hairline),
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pengingat lanjut baca',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Dikirim saat buku nganggur 7 hari.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: p.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: prefs.readingReminderEnabled,
                                onChanged: (enabled) async {
                                  if (enabled && !permissionGranted) {
                                    final ok = await context
                                        .read<AuthState>()
                                        .requestNotificationPermission();
                                    if (!context.mounted) return;
                                    context
                                        .read<PreferencesState>()
                                        .setNotificationPermissionGranted(ok);
                                  }
                                  if (!context.mounted) return;
                                  await context
                                      .read<PreferencesState>()
                                      .setReadingReminderEnabled(enabled);
                                  if (!context.mounted) return;
                                  await context
                                      .read<AuthState>()
                                      .updateReminderPreference(enabled);
                                },
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          color: p.hairline,
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                        ),
                        InkWell(
                          key: const Key('btn_test_notification'),
                          onTap: () async {
                            final authState = context.read<AuthState>();
                            if (!permissionGranted) {
                              final ok =
                                  await authState.requestNotificationPermission();
                              if (!context.mounted) return;
                              context
                                  .read<PreferencesState>()
                                  .setNotificationPermissionGranted(ok);
                            }
                            await authState.sendTestReminderNotification();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Notifikasi uji dikirim & disimpan ke Firestore.',
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Kirim notifikasi uji',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: p.nila,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.notifications_active_outlined,
                                  size: 18,
                                  color: p.nila,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (auth.fcmToken != null &&
                            auth.fcmToken!.isNotEmpty) ...[
                          Divider(
                            color: p.hairline,
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                          ),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: auth.fcmToken!),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Token FCM disalin.'),
                                ),
                              );
                            },
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(AppRadii.card),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Token FCM: ${auth.fcmToken}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTheme.meta(context),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.copy_rounded,
                                    size: 16,
                                    color: p.nila,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),

                  // Penyimpanan di perangkat
                  Text(
                    'Penyimpanan di perangkat',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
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
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Cache hasil pencarian',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: p.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Tetap terbuka saat sinyal hilang.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: p.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              key: const Key('btn_clear_cache'),
                              onPressed: () async {
                                await context.read<CatalogState>().clearCache();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Cache pencarian dibersihkan.',
                                    ),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 42),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Bersihkan',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: cacheRatio > 0 ? cacheRatio : 0.02,
                            minHeight: 6,
                            backgroundColor: p.skeleton,
                            valueColor: AlwaysStoppedAnimation<Color>(p.nila),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$cacheMbText MB terpakai dari batas 40 MB',
                          style: TextStyle(fontSize: 12.5, color: p.inkMuted),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),
                  Center(
                    child: Text(
                      'LanjutBaca 1.0.0 · Katalog buku & daftar bacaan',
                      style: AppTheme.meta(context),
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
