import 'package:firebase_auth/firebase_auth.dart';

class AuthUser {
  const AuthUser({
    required this.uid,
    required this.email,
    this.displayName,
  });

  final String uid;
  final String email;
  final String? displayName;

  String get firstName {
    final name = displayName?.trim() ?? '';
    if (name.isNotEmpty) {
      return name.split(RegExp(r'\s+')).first;
    }
    if (email.contains('@')) {
      final prefix = email.split('@').first;
      final parts = prefix.split(RegExp(r'[._-]+'));
      if (parts.isNotEmpty && parts.first.isNotEmpty) {
        final first = parts.first;
        return '${first[0].toUpperCase()}${first.substring(1)}';
      }
    }
    return 'Mahasiswa';
  }

  String get fullName {
    final name = displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    return firstName;
  }

  String get initials {
    final parts = fullName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return 'BK';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

abstract class AuthService {
  Stream<AuthUser?> authStateChanges();
  AuthUser? get currentUser;
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  });
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  });
  Future<void> sendPasswordResetEmail(String email);
  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  // ignore: prefer_initializing_formals
  FirebaseAuthService({FirebaseAuth? auth}) : _auth = auth;

  final FirebaseAuth? _auth;

  FirebaseAuth get _instance => _auth ?? FirebaseAuth.instance;

  AuthUser? _mapUser(User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }

  @override
  Stream<AuthUser?> authStateChanges() =>
      _instance.authStateChanges().map(_mapUser);

  @override
  AuthUser? get currentUser => _mapUser(_instance.currentUser);

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final mapped = _mapUser(cred.user);
    if (mapped == null) {
      throw FirebaseAuthException(
        code: 'user-null',
        message: 'Gagal memuat data pengguna.',
      );
    }
    return mapped;
  }

  @override
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final cred = await _instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (displayName != null && displayName.trim().isNotEmpty) {
      await cred.user?.updateDisplayName(displayName.trim());
      await cred.user?.reload();
    }
    final mapped = _mapUser(_instance.currentUser ?? cred.user);
    if (mapped == null) {
      throw FirebaseAuthException(
        code: 'user-null',
        message: 'Gagal membuat akun pengguna.',
      );
    }
    return mapped;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _instance.sendPasswordResetEmail(email: email.trim());
  }

  @override
  Future<void> signOut() => _instance.signOut();
}
