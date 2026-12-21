import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/login_page.dart';
import 'pages/main_shell_page.dart';
import 'pages/notification_permission_page.dart';
import 'pages/splash_page.dart';
import 'state/auth_state.dart';
import 'state/preferences_state.dart';
import 'state/reading_list_state.dart';

/// Page 3 flow: Splash -> AuthGate (cek sesi Firebase) ->
/// Masuk / Daftar -> Izin notifikasi -> Katalog (MainShellPage).
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    this.showSplash = true,
  });

  final bool showSplash;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _lastBoundUid;
  late bool _showingSplash;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _showingSplash = widget.showSplash;
    if (_showingSplash) {
      _splashTimer = Timer(const Duration(milliseconds: 400), () {
        if (mounted) {
          setState(() => _showingSplash = false);
        }
      });
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userUid = context.select<AuthState, String?>((s) => s.user?.uid);
    final pendingNotifPrompt = context.select<AuthState, bool>(
      (s) => s.pendingNotificationPrompt,
    );
    final notifSeen = context.select<PreferencesState, bool>(
      (s) => s.notificationOnboardingSeen,
    );
    final prefsReady = context.select<PreferencesState, bool>(
      (s) => s.initialized,
    );

    if (userUid != _lastBoundUid) {
      _lastBoundUid = userUid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ReadingListState>().bindUser(userUid);
      });
    }

    if (_showingSplash || (widget.showSplash && !prefsReady)) {
      return const SplashPage();
    }

    if (userUid == null) {
      return const LoginPage();
    }

    if (pendingNotifPrompt && !notifSeen) {
      return const NotificationPermissionPage();
    }

    return const MainShellPage();
  }
}
