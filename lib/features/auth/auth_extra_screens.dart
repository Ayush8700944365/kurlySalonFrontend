import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/status_states.dart';
import 'package:kurly_saloon/data/repositories/auth_repository.dart';
import 'package:kurly_saloon/domain/models/auth_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:kurly_saloon/features/common/static_info_screens.dart';
import 'package:pinput/pinput.dart';

class AccountVerificationScreen extends ConsumerStatefulWidget {
  const AccountVerificationScreen({super.key});

  @override
  ConsumerState<AccountVerificationScreen> createState() =>
      _AccountVerificationScreenState();
}

class _AccountVerificationScreenState
    extends ConsumerState<AccountVerificationScreen> {
  UserProfileResponse? _freshProfile;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final me = await ref.read(authRepositoryProvider).getMe();
      if (!mounted) return;
      setState(() {
        _freshProfile = me;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.displayMessage : e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final profile = _freshProfile ?? auth.profile;
    final session = auth.session;
    final isActive = profile?.active ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Account Verification')),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 620,
          child: RefreshIndicator(
            onRefresh: _refreshStatus,
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              children: [
                AppSurfaceCard(
                  child: Column(
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: (isActive ? AppColors.success : AppColors.warning)
                              .withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isActive
                              ? Icons.verified_user_rounded
                              : Icons.pending_actions_rounded,
                          size: 36,
                          color:
                              isActive ? AppColors.success : AppColors.warning,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isActive
                            ? 'Account Verified & Active'
                            : 'Verification Pending / Inactive',
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isActive
                            ? 'Your credentials and role permissions are active on the KurlySaloon backend.'
                            : 'Refresh status below or contact support if your account stays inactive.',
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (_error != null) ...[
                  AppSurfaceCard(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderColor: AppColors.error.withValues(alpha: 0.35),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppFormSection(
                  title: 'Registered Identity',
                  icon: Icons.badge_outlined,
                  children: [
                    AppKeyValueRow(
                      label: 'Full Name',
                      value: profile?.name ?? session?.name ?? 'Guest User',
                    ),
                    AppKeyValueRow(
                      label: 'Email',
                      value: profile?.email ?? session?.email ?? '-',
                    ),
                    AppKeyValueRow(
                      label: 'Phone',
                      value: (profile?.phone ?? '').isEmpty
                          ? 'Not added'
                          : profile!.phone,
                    ),
                    AppKeyValueRow(
                      label: 'Assigned Role',
                      value: profile?.role.label ?? session?.role.label ?? '-',
                    ),
                    if (profile?.createdAt != null)
                      AppKeyValueRow(
                        label: 'Joined',
                        value: DateTimeUtils.displayDate(profile!.createdAt!),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: _loading ? null : _refreshStatus,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.refresh_rounded),
                  label: const Text('Refresh Account Status'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => context.push('/settings'),
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('Settings & Notifications'),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => showLogoutConfirmationDialog(context, ref),
                  icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                  label: const Text(
                    'Sign Out',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailCtrl;
  final _otpCtrl = TextEditingController();
  bool _sending = false;
  bool _otpRequested = false;
  int _expiresMin = 10;
  String? _devOtp;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail ?? '');
    if (_emailCtrl.text.isNotEmpty) {
      _otpRequested = true;
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (Validators.email(_emailCtrl.text) != null) {
      AppSnackbar.showError(context, 'Enter a valid email address first.');
      return;
    }
    setState(() => _sending = true);
    try {
      final res =
          await ref.read(authRepositoryProvider).forgotPassword(_emailCtrl.text);
      if (!mounted) return;
      setState(() {
        _otpRequested = true;
        _expiresMin = res.expiresInMinutes;
        _devOtp = res.devOtp;
      });
      AppSnackbar.showSuccess(context, res.message);
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _continueToReset() {
    if (!_formKey.currentState!.validate()) return;
    if (Validators.otp(_otpCtrl.text) != null) {
      AppSnackbar.showError(context, 'Enter the 6-digit verification code.');
      return;
    }
    context.push(
      '/reset-password',
      extra: {
        'email': _emailCtrl.text.trim(),
        'otp': _otpCtrl.text.trim(),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final defaultPin = PinTheme(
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
      appBar: AppBar(title: const Text('OTP Verification')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: ResponsiveContainer(
            maxWidth: 520,
            child: Form(
              key: _formKey,
              child: AppFormSection(
                title: 'Verify Security Code',
                subtitle: _otpRequested
                    ? 'Enter the 6-digit OTP sent to ${_emailCtrl.text} (valid $_expiresMin min).'
                    : 'Request a 6-digit verification OTP to proceed.',
                icon: Icons.mark_email_read_outlined,
                children: [
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                    decoration: const InputDecoration(
                      label: AppFormLabel('Email Address', requiredField: true),
                      prefixIcon: Icon(Icons.mail_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: _sending ? null : _sendOtp,
                      icon: const Icon(Icons.send_rounded, size: 16),
                      label: Text(_otpRequested ? 'Resend OTP' : 'Send OTP'),
                    ),
                  ),
                  if (_devOtp != null && _devOtp!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    AppSurfaceCard(
                      color: AppColors.mintTint,
                      borderColor: AppColors.primary.withValues(alpha: 0.35),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.developer_mode_rounded,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Dev OTP: $_devOtp',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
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
                  ],
                  const SizedBox(height: 16),
                  Center(
                    child: Pinput(
                      controller: _otpCtrl,
                      length: 6,
                      defaultPinTheme: defaultPin,
                      focusedPinTheme: defaultPin.copyWith(
                        decoration: defaultPin.decoration?.copyWith(
                          border: Border.all(color: cs.primary, width: 1.8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _continueToReset,
                    child: const Text('Continue to Reset Password'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({
    super.key,
    this.initialEmail = '',
    this.initialOtp = '',
  });

  final String initialEmail;
  final String initialOtp;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailCtrl;
  late final TextEditingController _otpCtrl;
  final _pwCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
    _otpCtrl = TextEditingController(text: widget.initialOtp);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _pwCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final msg = await ref.read(authRepositoryProvider).resetPassword(
            email: _emailCtrl.text,
            otp: _otpCtrl.text,
            newPassword: _pwCtrl.text,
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
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Set New Password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: ResponsiveContainer(
            maxWidth: 520,
            child: Form(
              key: _formKey,
              child: AppFormSection(
                title: 'Create a New Password',
                subtitle:
                    'Resetting your password logs out older active sessions automatically.',
                icon: Icons.lock_reset_rounded,
                children: [
                  TextFormField(
                    controller: _emailCtrl,
                    validator: Validators.email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      label: AppFormLabel('Email Address', requiredField: true),
                      prefixIcon: Icon(Icons.mail_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _otpCtrl,
                    validator: Validators.otp,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      label: AppFormLabel('6-Digit OTP', requiredField: true),
                      prefixIcon: Icon(Icons.pin_outlined),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _pwCtrl,
                    obscureText: _obscure,
                    validator: (v) => Validators.password(v, min: 8, max: 100),
                    decoration: InputDecoration(
                      label: const AppFormLabel(
                        'New Password (8-100 chars)',
                        requiredField: true,
                      ),
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirmCtrl,
                    obscureText: _obscure,
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'Please confirm your password';
                      }
                      if (v != _pwCtrl.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                    decoration: const InputDecoration(
                      label:
                          AppFormLabel('Confirm Password', requiredField: true),
                      prefixIcon: Icon(Icons.verified_outlined),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _submitting
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _submitting ? null : _submit,
                          child: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Update Password'),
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
    );
  }
}
