import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';
import '../state/preferences_state.dart';
import '../theme/app_theme.dart';
import '../widgets/password_text_controller.dart';

/// Page 6: Daftar akun (Register) screen with campus email hint & password
/// strength bar.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = PasswordTextController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  int _passwordStrength(String value) {
    if (value.isEmpty) return 0;
    int score = 0;
    if (value.length >= 6) score++;
    if (value.length >= 8 && RegExp(r'[0-9]').hasMatch(value)) score++;
    if (value.length >= 10 &&
        RegExp(r'[A-Z]').hasMatch(value) &&
        RegExp(r'[^a-zA-Z0-9]').hasMatch(value)) {
      score++;
    } else if (value.length >= 10 && RegExp(r'[A-Z]').hasMatch(value)) {
      score++;
    }
    return score.clamp(1, 3);
  }

  String _strengthLabel(int score) {
    switch (score) {
      case 1:
        return 'Lemah';
      case 2:
        return 'Cukup kuat';
      case 3:
        return 'Kuat';
      default:
        return 'Minimal 8 karakter';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthState>();
    final prefs = context.read<PreferencesState>();
    final email = _emailController.text.trim();
    final ok = await auth.register(
      email: email,
      password: _passwordController.text,
      displayName: _nameController.text,
      promptNotificationsIfUnseen: !prefs.notificationOnboardingSeen,
    );
    if (ok) {
      await prefs.addSavedEmail(email);
      TextInput.finishAutofillContext();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isBusy = context.select<AuthState, bool>((s) => s.isBusy);
    final errorMessage =
        context.select<AuthState, String?>((s) => s.errorMessage);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () {
                  context.read<AuthState>().clearError();
                  Navigator.pop(context);
                },
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
                icon: Icon(Icons.chevron_left_rounded, size: 30, color: p.ink),
              ),
              const SizedBox(height: 12),
              Text(
                'Buat rak\npertamamu.',
                style: AppTheme.displayHeadline(context),
              ),
              const SizedBox(height: 10),
              Text(
                'Tiga isian, lalu langsung bisa menyimpan buku.',
                style: AppTheme.body(context, color: p.inkMuted),
              ),
              const SizedBox(height: 24),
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
                  child: Text(
                    errorMessage,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nama lengkap',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const Key('field_name'),
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: 'Rizki Pratama',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama lengkap wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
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
                      key: const Key('field_register_email'),
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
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
                      key: const Key('field_register_password'),
                      controller: _passwordController,
                      autocorrect: false,
                      enableInteractiveSelection: !_obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: '••••••••••',
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                              _passwordController.obscure = _obscurePassword;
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
                    const SizedBox(height: 10),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _passwordController,
                      builder: (context, value, _) {
                        final pwdScore = _passwordStrength(value.text);
                        return Row(
                          children: [
                            for (int i = 1; i <= 3; i++) ...[
                              if (i > 1) const SizedBox(width: 6),
                              Expanded(
                                child: Container(
                                  height: 4,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(99),
                                    color: i <= pwdScore
                                        ? (pwdScore == 1
                                            ? AppColors.danger
                                            : AppColors.tabGreen)
                                        : p.hairline,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(width: 12),
                            Text(
                              _strengthLabel(pwdScore),
                              style: AppTheme.meta(context),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('btn_register_submit'),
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
                            : const Text('Buat akun'),
                      ),
                    ),
                  ],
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
                      'Sudah punya akun?',
                      style: TextStyle(fontSize: 14, color: p.inkMuted),
                    ),
                    InkWell(
                      onTap: () {
                        context.read<AuthState>().clearError();
                        Navigator.pop(context);
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Text(
                          'Masuk',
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
