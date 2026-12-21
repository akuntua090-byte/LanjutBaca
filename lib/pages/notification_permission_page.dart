import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';
import '../state/preferences_state.dart';
import '../theme/app_theme.dart';
import '../widgets/lanjut_baca_illustrations.dart';

/// Page 7: Izin notifikasi (Notification permission onboarding) shown after
/// login/register when user hasn't decided yet.
class NotificationPermissionPage extends StatefulWidget {
  const NotificationPermissionPage({super.key});

  @override
  State<NotificationPermissionPage> createState() =>
      _NotificationPermissionPageState();
}

class _NotificationPermissionPageState
    extends State<NotificationPermissionPage> {
  bool _requesting = false;

  Future<void> _allow() async {
    setState(() => _requesting = true);
    final auth = context.read<AuthState>();
    final prefs = context.read<PreferencesState>();
    final granted = await auth.requestNotificationPermission();
    prefs.setNotificationPermissionGranted(granted);
    await prefs.setReadingReminderEnabled(granted);
    await prefs.markNotificationOnboardingSeen();
    if (mounted) {
      setState(() => _requesting = false);
    }
  }

  Future<void> _skip() async {
    final auth = context.read<AuthState>();
    final prefs = context.read<PreferencesState>();
    await prefs.markNotificationOnboardingSeen();
    auth.dismissNotificationPrompt();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('btn_notif_skip'),
                  onPressed: _requesting ? null : _skip,
                  style: TextButton.styleFrom(foregroundColor: p.inkMuted),
                  child: const Text('Nanti saja'),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      const Center(child: NotificationBookIllustration()),
                      const SizedBox(height: 24),
                      Text(
                        'Boleh kami ingatkan?',
                        style: AppTheme.displayHeadline(context)
                            .copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Kalau ada buku di rak Sedang dibaca yang tidak kamu buka selama 7 hari, kami kirim satu pengingat. Tidak ada notifikasi lain.',
                        style: AppTheme.body(context, color: p.inkMuted),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          border: Border.all(color: p.hairline),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 28,
                              height: 12,
                              margin: const EdgeInsets.only(top: 5),
                              decoration: BoxDecoration(
                                color: AppColors.tabYellow,
                                borderRadius: BorderRadius.circular(3.5),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: AppTheme.body(context)
                                      .copyWith(fontSize: 14),
                                  children: const [
                                    TextSpan(text: 'Hanya buku di rak '),
                                    TextSpan(
                                      text: 'Sedang dibaca',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    TextSpan(
                                      text:
                                          '. Rak lain tidak mengirim apa pun.',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          border: Border.all(color: p.hairline),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.settings_outlined,
                                size: 22,
                                color: p.nila,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: AppTheme.body(context)
                                      .copyWith(fontSize: 14),
                                  children: const [
                                    TextSpan(
                                      text: 'Bisa dimatikan kapan saja lewat ',
                                    ),
                                    TextSpan(
                                      text: 'Pengaturan.',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('btn_notif_allow'),
                  onPressed: _requesting ? null : _allow,
                  child: _requesting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Izinkan notifikasi'),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Token perangkat disimpan di Firestore supaya pengingat sampai ke HP ini.',
                textAlign: TextAlign.center,
                style: AppTheme.meta(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
