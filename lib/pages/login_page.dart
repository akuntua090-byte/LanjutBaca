import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';
import '../state/preferences_state.dart';
import '../theme/app_theme.dart';
import '../widgets/password_text_controller.dart';
import 'register_page.dart';

/// Page 5: Masuk (Login) screen for LanjutBaca.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = PasswordTextController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthState>();
    final prefs = context.read<PreferencesState>();
    final email = _emailController.text.trim();
    final ok = await auth.signIn(
      email: email,
      password: _passwordController.text,
      promptNotificationsIfUnseen: !prefs.notificationOnboardingSeen,
    );
    if (ok) {
      await prefs.addSavedEmail(email);
      TextInput.finishAutofillContext();
    }
  }

  Future<void> _openForgotPassword() async {
    FocusScope.of(context).unfocus();
    final p = context.palette;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      builder: (_) => _ForgotPasswordSheet(
        initialEmail: _emailController.text.trim(),
      ),
    );
  }

  void _openRegister() {
    context.read<AuthState>().clearError();
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const RegisterPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isBusy = context.select<AuthState, bool>((s) => s.isBusy);
    final errorMessage =
        context.select<AuthState, String?>((s) => s.errorMessage);
    final savedEmails =
        context.select<PreferencesState, List<String>>((s) => s.savedEmails);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Brand mark
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 30,
                      height: 30,
                      cacheWidth: 96,
                      cacheHeight: 96,
                      fit: BoxFit.cover,
                    ),
                  ),
                          const SizedBox(width: 10),
                          Text(
                            'LanjutBaca',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'Masuk dulu,\nrakmu sudah\nnunggu.',
                        style: AppTheme.displayHeadline(context),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Masuk dengan email supaya daftar bacaan dan progres halamanmu ikut di semua perangkat.',
                        style: AppTheme.body(context, color: p.inkMuted),
                      ),
                      const SizedBox(height: 28),
                      if (errorMessage != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: p.isDark
                                ? AppColors.danger.withValues(alpha: 0.16)
                                : AppColors.dangerSoft,
                            borderRadius: BorderRadius.circular(AppRadii.card),
                            border: Border.all(color: AppColors.dangerBorder),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AppColors.danger,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  errorMessage,
                                  style: const TextStyle(
                                    color: AppColors.danger,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      AutofillGroup(
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Email',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: p.ink,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                key: const Key('field_email'),
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  hintText: 'nama@email.com',
                                ),
                                validator: (value) {
                                  final text = value?.trim() ?? '';
                                  if (text.isEmpty) return 'Email wajib diisi.';
                                  if (!text.contains('@')) {
                                    return 'Format email tidak valid.';
                                  }
                                  return null;
                                },
                              ),
                              if (savedEmails.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: savedEmails.map((saved) {
                                    return Material(
                                      color: p.nilaSoft,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.pill,
                                        ),
                                        onTap: () {
                                          _emailController.text = saved;
                                          _emailController.selection =
                                              TextSelection.collapsed(
                                            offset: saved.length,
                                          );
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            12,
                                            6,
                                            6,
                                            6,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.history_rounded,
                                                size: 14,
                                                color: p.nila,
                                              ),
                                              const SizedBox(width: 6),
                                              ConstrainedBox(
                                                constraints:
                                                    const BoxConstraints(
                                                  maxWidth: 220,
                                                ),
                                                child: Text(
                                                  saved,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w500,
                                                    color: p.ink,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              GestureDetector(
                                                onTap: () => context
                                                    .read<PreferencesState>()
                                                    .removeSavedEmail(saved),
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.all(2),
                                                  child: Icon(
                                                    Icons.close_rounded,
                                                    size: 14,
                                                    color: p.inkMuted,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                              const SizedBox(height: 18),
                              Text(
                                'Kata sandi',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: p.ink,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                key: const Key('field_password'),
                                controller: _passwordController,
                                autocorrect: false,
                                autofillHints: const [AutofillHints.password],
                                enableInteractiveSelection: !_obscurePassword,
                                textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                hintText: '••••••••',
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                      _passwordController.obscure =
                                          _obscurePassword;
                                    });
                                  },
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: p.inkMuted,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                final text = value ?? '';
                                if (text.length < 6) {
                                  return 'Kata sandi minimal 6 karakter.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Minimal 6 karakter.',
                              style: AppTheme.meta(context),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                key: const Key('btn_auth_submit'),
                                onPressed: isBusy ? null : _submit,
                                child: isBusy
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Masuk'),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Center(
                              child: TextButton(
                                onPressed: isBusy ? null : _openForgotPassword,
                                child: const Text('Lupa kata sandi'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ),
                      const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: p.nilaSoft,
                          borderRadius: BorderRadius.circular(AppRadii.card),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Belum punya akun?',
                              style: TextStyle(
                                fontSize: 14,
                                color: p.inkMuted,
                              ),
                            ),
                            InkWell(
                              key: const Key('tab_register'),
                              onTap: _openRegister,
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 4,
                                ),
                                child: Text(
                                  'Daftar',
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
                    ],
                  ),
                ),
              ),
            );
  }
}

class _ForgotPasswordSheet extends StatefulWidget {
  const _ForgotPasswordSheet({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<_ForgotPasswordSheet> {
  late final TextEditingController _controller;
  bool _sending = false;
  String? _statusText;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    final email = _controller.text.trim();
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) {
      setState(() {
        _isError = true;
        _statusText = 'Masukkan alamat email yang valid.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _statusText = null;
    });

    final err = await context.read<AuthState>().sendPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (err == null) {
        _isError = false;
        _statusText =
            'Tautan atur ulang kata sandi telah dikirim ke $email. Cek kotak masuk atau folder Spam.';
      } else {
        _isError = true;
        _statusText = err;
      }
    });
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
            const SizedBox(height: 20),
            Text('Lupa kata sandi', style: AppTheme.sectionTitle(context)),
            const SizedBox(height: 6),
            Text(
              'Masukkan email akunmu. Kami akan kirim tautan untuk membuat kata sandi baru.',
              style: AppTheme.body(context, color: p.inkMuted)
                  .copyWith(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _sending ? null : _sendResetLink(),
              decoration: const InputDecoration(
                hintText: 'nama@email.com',
              ),
            ),
            if (_statusText != null) ...[
              const SizedBox(height: 12),
              Text(
                _statusText!,
                style: TextStyle(
                  fontSize: 13,
                  color: _isError ? AppColors.danger : AppColors.successText,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _sending ? null : _sendResetLink,
                child: Text(_sending ? 'Mengirim...' : 'Kirim tautan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
