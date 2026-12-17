import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_form_field.dart';
import '../widgets/oauth_button_row.dart';
import '../widgets/rupaka_brand_mark.dart';
import 'login_screen.dart';

/// Layar Pendaftaran Rupaka: Nama Lengkap, Username, Email, Kata Sandi + OAuth Google/Facebook.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    this.onNavigateToLogin,
    this.onRegisterSuccess,
  });

  final VoidCallback? onNavigateToLogin;
  final VoidCallback? onRegisterSuccess;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final success = await auth.signUpWithEmail(
      email: _emailController.text,
      password: _passwordController.text,
      fullName: _fullNameController.text,
      username: _usernameController.text,
    );
    if (!mounted) return;
    if (success) {
      widget.onRegisterSuccess?.call();
    }
  }

  Future<void> _submitOAuth(OAuthProvider provider) async {
    FocusScope.of(context).unfocus();
    await context.read<AuthProvider>().signInWithOAuth(provider);
  }

  void _goToLogin() {
    context.read<AuthProvider>().clearMessages();
    if (widget.onNavigateToLogin != null) {
      widget.onNavigateToLogin!();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: RupakaBrandMark(iconSize: 34, wordmarkSize: 22),
                    ),
                    const SizedBox(height: 24),
                    _RegisterModeTabs(onSelectLogin: _goToLogin),
                    const SizedBox(height: 22),
                    Text('Buat akun Rupaka', style: textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      'Satu akun untuk mempublikasikan karya digital sekaligus mengoleksi aset berlisensi.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (auth.errorMessage != null) ...[
                      _RegisterFeedbackBanner(
                        message: auth.errorMessage!,
                        isError: true,
                      ),
                      const SizedBox(height: 16),
                    ] else if (auth.infoMessage != null) ...[
                      _RegisterFeedbackBanner(
                        message: auth.infoMessage!,
                        isError: false,
                      ),
                      const SizedBox(height: 16),
                    ],
                    AuthFormField(
                      label: 'Nama Lengkap',
                      controller: _fullNameController,
                      hintText: 'Contoh: Rendi Wija Kusuma',
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      prefixIcon: Icons.person_outline_rounded,
                      enabled: !auth.isAnyBusy,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Nama lengkap wajib diisi.';
                        }
                        if (text.length < 3) {
                          return 'Nama lengkap minimal 3 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    AuthFormField(
                      label: 'Username',
                      controller: _usernameController,
                      hintText: 'nama_kreator',
                      helperText: 'Huruf kecil, angka, atau garis bawah (_).',
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newUsername],
                      prefixIcon: Icons.alternate_email_rounded,
                      enabled: !auth.isAnyBusy,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Username wajib diisi.';
                        }
                        if (text.length < 3) {
                          return 'Username minimal 3 karakter.';
                        }
                        if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(text)) {
                          return 'Gunakan hanya huruf, angka, dan garis bawah (_).';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    AuthFormField(
                      label: 'Email',
                      controller: _emailController,
                      hintText: 'nama@email.com',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      prefixIcon: Icons.mail_outline_rounded,
                      enabled: !auth.isAnyBusy,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Email wajib diisi.';
                        }
                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(text)) {
                          return 'Masukkan alamat email yang valid.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    AuthFormField(
                      label: 'Kata Sandi',
                      controller: _passwordController,
                      hintText: 'Minimal 6 karakter',
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      prefixIcon: Icons.lock_outline_rounded,
                      enabled: !auth.isAnyBusy,
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? 'Tampilkan kata sandi'
                            : 'Sembunyikan kata sandi',
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                          color: colors.textSecondary,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Kata sandi wajib diisi.';
                        }
                        if (value.length < 6) {
                          return 'Kata sandi minimal 6 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    AuthFormField(
                      label: 'Konfirmasi Kata Sandi',
                      controller: _confirmPasswordController,
                      hintText: 'Ulangi kata sandi',
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      prefixIcon: Icons.lock_outline_rounded,
                      enabled: !auth.isAnyBusy,
                      onFieldSubmitted: (_) => _submitRegister(),
                      suffixIcon: IconButton(
                        tooltip: _obscureConfirm
                            ? 'Tampilkan konfirmasi sandi'
                            : 'Sembunyikan konfirmasi sandi',
                        onPressed: () => setState(
                          () => _obscureConfirm = !_obscureConfirm,
                        ),
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                          color: colors.textSecondary,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Konfirmasi kata sandi wajib diisi.';
                        }
                        if (value != _passwordController.text) {
                          return 'Konfirmasi kata sandi tidak cocok.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),
                    ElevatedButton(
                      onPressed: auth.isAnyBusy ? null : _submitRegister,
                      child: auth.isLoading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onPrimary,
                              ),
                            )
                          : const Text('Buat Akun'),
                    ),
                    const SizedBox(height: 24),
                    OAuthButtonRow(
                      loadingProvider: auth.oauthLoadingProvider,
                      disabled: auth.isLoading,
                      onSelectProvider: _submitOAuth,
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Sudah punya akun?',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        TextButton(
                          onPressed: auth.isAnyBusy ? null : _goToLogin,
                          child: const Text('Masuk'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegisterModeTabs extends StatelessWidget {
  const _RegisterModeTabs({required this.onSelectLogin});

  final VoidCallback onSelectLogin;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onSelectLogin,
              borderRadius: BorderRadius.circular(AppTheme.radiusChip),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.center,
                child: Text(
                  'Masuk',
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                border: Border.all(color: colors.border),
              ),
              child: Text(
                'Daftar',
                style: textTheme.labelLarge?.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegisterFeedbackBanner extends StatelessWidget {
  const _RegisterFeedbackBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final accent = isError ? colors.danger : colors.success;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 20,
            color: accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textPrimary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
