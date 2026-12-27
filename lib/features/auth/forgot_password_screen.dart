import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/status_states.dart';
import 'package:kurly_saloon/data/repositories/auth_repository.dart';
import 'package:pinput/pinput.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _otpSent = false;
  bool _loading = false;
  bool _obscure = true;
  int _expiresInMinutes = 10;
  String? _devOtp;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_emailFormKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final res =
          await ref.read(authRepositoryProvider).forgotPassword(_emailCtrl.text);
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _expiresInMinutes = res.expiresInMinutes;
        _devOtp = res.devOtp;
      });
      AppSnackbar.showSuccess(context, res.message);
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_resetFormKey.currentState!.validate()) return;
    if (Validators.otp(_otpCtrl.text) != null) {
      AppSnackbar.showError(context, 'Please enter the 6-digit OTP.');
      return;
    }
    setState(() => _loading = true);
    try {
      final msg = await ref.read(authRepositoryProvider).resetPassword(
            email: _emailCtrl.text,
            otp: _otpCtrl.text,
            newPassword: _passwordCtrl.text,
          );
      if (!mounted) return;
      context.pushReplacement(
        '/action-result',
        extra: ActionResultArgs(
          isSuccess: true,
          title: 'Password Updated',
          message: msg,
          primaryLabel: 'Sign In Now',
          primaryRoute: '/login',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.displayMessage : e.toString();
      context.push(
        '/action-result',
        extra: ActionResultArgs(
          isSuccess: false,
          title: 'Password Update Failed',
          message: msg,
          primaryLabel: 'Try Again',
          secondaryLabel: 'Back to Sign In',
          secondaryRoute: '/login',
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final defaultPinTheme = PinTheme(
      width: 46,
      height: 54,
      textStyle: Theme.of(context).textTheme.titleLarge,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outline),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: ResponsiveContainer(
            maxWidth: 520,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: !_otpSent
                  ? Form(
                      key: _emailFormKey,
                      child: AppFormSection(
                        key: const ValueKey('step1'),
                        title: 'Request 6-Digit OTP',
                        subtitle:
                            'Enter your registered email to receive a reset code valid for $_expiresInMinutes minutes.',
                        icon: Icons.mark_email_read_outlined,
                        children: [
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            validator: Validators.email,
                            decoration: const InputDecoration(
                              label: AppFormLabel(
                                'Email Address',
                                requiredField: true,
                              ),
                              hintText: 'you@example.com',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _loading
                                      ? null
                                      : () => Navigator.of(context).pop(),
                                  child: const Text('Cancel'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton(
                                  onPressed: _loading ? null : _sendOtp,
                                  child: _loading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text('Send OTP'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  : Form(
                      key: _resetFormKey,
                      child: AppFormSection(
                        key: const ValueKey('step2'),
                        title: 'Verify OTP & New Password',
                        subtitle:
                            'Sent to ${_emailCtrl.text} (valid $_expiresInMinutes min). Resetting invalidates old sessions.',
                        icon: Icons.lock_reset_rounded,
                        children: [
                          if (_devOtp != null && _devOtp!.isNotEmpty) ...[
                            AppSurfaceCard(
                              color: AppColors.mintTint,
                              borderColor:
                                  AppColors.primary.withValues(alpha: 0.35),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.developer_mode_rounded,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Dev OTP: $_devOtp',
                                      style: const TextStyle(
                                        color: AppColors.primaryDark,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => _otpCtrl.text = _devOtp!,
                                    child: const Text('Autofill'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          Center(
                            child: Pinput(
                              controller: _otpCtrl,
                              length: 6,
                              defaultPinTheme: defaultPinTheme,
                              focusedPinTheme: defaultPinTheme.copyWith(
                                decoration: defaultPinTheme.decoration?.copyWith(
                                  border: Border.all(
                                    color: cs.primary,
                                    width: 1.8,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: _passwordCtrl,
                            obscureText: _obscure,
                            validator: (v) =>
                                Validators.password(v, min: 8, max: 100),
                            decoration: InputDecoration(
                              label: const AppFormLabel(
                                'New Password (8-100 chars)',
                                requiredField: true,
                              ),
                              prefixIcon: const Icon(Icons.lock_reset_rounded),
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _loading
                                      ? null
                                      : () => setState(() => _otpSent = false),
                                  child: const Text('Change Email'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton(
                                  onPressed: _loading ? null : _resetPassword,
                                  child: _loading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text('Reset Password'),
                                ),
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
