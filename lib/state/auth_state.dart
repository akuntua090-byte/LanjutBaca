// ignore_for_file: prefer_initializing_formals
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../services/auth_service.dart';
import '../services/fcm_service.dart';
import '../services/firestore_reading_service.dart';

class AuthState extends ChangeNotifier {
  AuthState({
    required AuthService authService,
    required ReadingRemoteService remoteService,
    required NotificationService notificationService,
  })  : _authService = authService,
        _remoteService = remoteService,
        _notificationService = notificationService {
    _user = _authService.currentUser;
    _authSub = _authService.authStateChanges().listen(_handleAuthChanged);
    if (_user != null) {
      _bindNotificationsStream(_user!.uid);
      _checkPermissionSilently();
    }
  }

  final AuthService _authService;
  final ReadingRemoteService _remoteService;
  final NotificationService _notificationService;

  StreamSubscription<AuthUser?>? _authSub;
  StreamSubscription<List<AppNotification>>? _notifSub;

  AuthUser? _user;
  bool _isBusy = false;
  String? _errorMessage;
  String? _fcmToken;
  bool _permissionGranted = false;
  bool _pendingNotificationPrompt = false;
  NotificationPayload? _lastNotification;
  List<AppNotification> _notifications = <AppNotification>[];

  AuthUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  String? get fcmToken => _fcmToken;
  bool get permissionGranted => _permissionGranted;
  bool get pendingNotificationPrompt => _pendingNotificationPrompt;
  NotificationPayload? get lastNotification => _lastNotification;
  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  void _bindNotificationsStream(String uid) {
    _notifSub?.cancel();
    _notifSub = _remoteService.watchNotifications(uid).listen(
      (remoteItems) {
        _notifications = remoteItems;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('AuthState notifications stream error: $error');
      },
    );
  }

  Future<void> _checkPermissionSilently() async {
    try {
      final status = await _notificationService.getPermissionStatus();
      _permissionGranted = status == AuthorizationStatus.authorized ||
          status == AuthorizationStatus.provisional;
      if (_permissionGranted) {
        _fcmToken = await _notificationService.getToken();
      }
      notifyListeners();
    } catch (_) {
      // Safe fallback offline or in tests.
    }
  }

  Future<void> _handleAuthChanged(AuthUser? nextUser) async {
    _user = nextUser;
    if (nextUser == null) {
      await _notifSub?.cancel();
      _notifSub = null;
      _notifications = <AppNotification>[];
      notifyListeners();
      return;
    }

    _bindNotificationsStream(nextUser.uid);
    notifyListeners();

    await _checkPermissionSilently();
    if (_permissionGranted) {
      await _initializeNotificationsForUser(nextUser);
    } else {
      await _syncProfileSafely(nextUser);
    }
  }

  Future<void> _syncProfileSafely(
    AuthUser user, {
    String? fcmToken,
    bool? readingReminderEnabled,
  }) async {
    try {
      await _remoteService.saveUserProfile(
        uid: user.uid,
        email: user.email,
        displayName: user.displayName,
        fcmToken: fcmToken ?? _fcmToken,
        readingReminderEnabled: readingReminderEnabled,
      );
    } catch (e) {
      debugPrint('AuthState saveUserProfile skipped: $e');
    }
  }

  Future<void> updateReminderPreference(bool enabled) async {
    final activeUser = _user;
    if (activeUser == null) return;
    await _syncProfileSafely(activeUser, readingReminderEnabled: enabled);
  }

  Future<bool> requestNotificationPermission() async {
    final activeUser = _user;
    if (activeUser == null) return false;
    final token = await _initializeNotificationsForUser(activeUser);
    _pendingNotificationPrompt = false;
    notifyListeners();
    return _permissionGranted || token != null;
  }

  void dismissNotificationPrompt() {
    if (!_pendingNotificationPrompt) return;
    _pendingNotificationPrompt = false;
    notifyListeners();
  }

  Future<String?> _initializeNotificationsForUser(AuthUser user) async {
    try {
      final token = await _notificationService.initialize(
        onMessageReceived: (payload) {
          _lastNotification = payload;
          final notif = AppNotification(
            id: 'fcm_${DateTime.now().millisecondsSinceEpoch}',
            title: payload.title,
            body: payload.body,
            createdAt: DateTime.now(),
            type: AppNotificationType.fcm,
            isRead: false,
          );
          _insertAndPersistNotification(notif);
        },
        onTokenRefreshed: (newToken) async {
          _fcmToken = newToken;
          notifyListeners();
          await _syncProfileSafely(user, fcmToken: newToken);
        },
      );
      _fcmToken = token;
      final status = await _notificationService.getPermissionStatus();
      _permissionGranted = token != null ||
          status == AuthorizationStatus.authorized ||
          status == AuthorizationStatus.provisional;
      notifyListeners();
      await _syncProfileSafely(
        user,
        fcmToken: token,
        readingReminderEnabled: _permissionGranted,
      );
      return token;
    } catch (e) {
      debugPrint('AuthState FCM init error: $e');
      return null;
    }
  }

  Future<void> _insertAndPersistNotification(AppNotification notif) async {
    _notifications = [
      notif,
      ..._notifications.where((item) => item.id != notif.id),
    ];
    notifyListeners();

    final uid = _user?.uid;
    if (uid != null && uid.isNotEmpty) {
      try {
        await _remoteService.saveNotification(uid, notif);
      } catch (e) {
        debugPrint('AuthState saveNotification error: $e');
      }
    }
  }

  Future<void> sendTestReminderNotification() async {
    const title = 'Pengingat bacaan LanjutBaca';
    const body =
        'Notifikasi aktif! Kamu akan diingatkan jika buku di rak Sedang dibaca belum dibuka 7 hari.';
    final notif = AppNotification(
      id: 'reminder_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      body: body,
      createdAt: DateTime.now(),
      type: AppNotificationType.readingReminder,
      isRead: false,
    );
    await _notificationService.showLocalNotification(title: title, body: body);
    await _insertAndPersistNotification(notif);
  }

  void addReviewSharedNotification(String bookTitle) {
    final notif = AppNotification(
      id: 'review_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Ulasan $bookTitle berhasil dibagikan.',
      body: 'Pembaca lain kini bisa melihat catatanmu di halaman buku.',
      createdAt: DateTime.now(),
      type: AppNotificationType.reviewShared,
      isRead: false,
      bookTitle: bookTitle,
    );
    _notificationService.showLocalNotification(
      title: notif.title,
      body: notif.body,
    );
    _insertAndPersistNotification(notif);
  }

  Future<void> markAllNotificationsRead() async {
    bool changed = false;
    final updated = <AppNotification>[];
    for (final item in _notifications) {
      if (!item.isRead) {
        updated.add(item.copyWith(isRead: true));
        changed = true;
      } else {
        updated.add(item);
      }
    }
    if (changed) {
      _notifications = updated;
      notifyListeners();
    }

    final uid = _user?.uid;
    if (uid != null && uid.isNotEmpty) {
      try {
        await _remoteService.markAllNotificationsRead(uid);
      } catch (e) {
        debugPrint('AuthState markAllNotificationsRead error: $e');
      }
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
    bool promptNotificationsIfUnseen = true,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authService.signInWithEmail(
        email: email,
        password: password,
      );
      if (promptNotificationsIfUnseen) {
        _pendingNotificationPrompt = true;
      }
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e.code, e.message);
      return false;
    } catch (e) {
      _errorMessage = 'Gagal masuk: $e';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    String? displayName,
    bool promptNotificationsIfUnseen = true,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authService.registerWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      if (promptNotificationsIfUnseen) {
        _pendingNotificationPrompt = true;
      }
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e.code, e.message);
      return false;
    } catch (e) {
      _errorMessage = 'Gagal mendaftar: $e';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    try {
      await _authService.sendPasswordResetEmail(email);
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapAuthError(e.code, e.message);
    } catch (e) {
      return 'Gagal mengirim tautan atur ulang: $e';
    }
  }

  Future<void> signOut() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _notifSub?.cancel();
      _notifSub = null;
      _notifications = <AppNotification>[];
      await _authService.signOut();
      _user = null;
      _pendingNotificationPrompt = false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void dismissNotification() {
    if (_lastNotification == null) return;
    _lastNotification = null;
    notifyListeners();
  }

  static String _mapAuthError(String code, String? fallback) {
    switch (code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi tidak sesuai.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      default:
        return fallback ?? 'Terjadi kesalahan autentikasi.';
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _notifSub?.cancel();
    super.dispose();
  }
}
