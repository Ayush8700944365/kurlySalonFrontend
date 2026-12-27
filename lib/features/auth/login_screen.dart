import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/server_config_sheet.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  Map<String, String> _serverFieldErrors = const {};

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverFieldErrors = const {});
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      final session = await ref.read(authProvider.notifier).login(
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          );
      if (!mounted) return;
      AppSnackbar.showSuccess(context, 'Welcome back, ${session.name}!');
      switch (session.role) {
        case UserRole.customer:
          context.go('/explore');
        case UserRole.salonOwner:
          context.go('/owner/dashboard');
        case UserRole.barber:
          context.go('/barber/home');
        case UserRole.admin:
          context.go('/admin/dashboard');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.validationErrors.isNotEmpty) {
        setState(() => _serverFieldErrors = e.validationErrors);
      }
      AppSnackbar.showError(context, e);
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseUrl = ref.watch(appConfigProvider).baseUrl;
    final flavor = ref.watch(appFlavorProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: ResponsiveContainer(
            maxWidth: 520,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.dns_outlined, size: 16),
                      label: Text(
                        baseUrl.replaceFirst(RegExp(r'^https?://'), ''),
                        overflow: TextOverflow.ellipsis,
                      ),
                      onPressed: () => showServerConfigSheet(context),
                    ),
                    const Spacer(),
                    if (flavor.allowsGuestExplore)
                      TextButton.icon(
                        onPressed: () {
                          ref.read(authProvider.notifier).enterGuestMode();
                          context.go('/explore');
                        },
                        icon: const Icon(Icons.explore_outlined, size: 18),
                        label: const Text('Browse Salons'),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                StaggeredEntrance(
                  index: 0,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: AppColors.brandHeroGradient,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 56,
                            height: 56,
                            color: AppColors.primary,
                            child: Image.asset(
                              'assets/images/kurly_logo.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                flavor.isAdminApp
                                    ? Icons.admin_panel_settings_rounded
                                    : (flavor.isPartnerApp
                                        ? Icons.storefront_rounded
                                        : Icons.content_cut_rounded),
                                color: AppColors.secondaryLight,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          flavor.isAdminApp
                              ? 'KurlySaloon Admin Portal'
                              : (flavor.isPartnerApp
                                  ? 'KurlySaloon Partner'
                                  : 'Sign in to KurlySaloon'),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          flavor.isAdminApp
                              ? 'Platform administration console. Moderate salons, launch global offers, manage users, adjust wallets & inspect server telemetry.'
                              : (flavor.isPartnerApp
                                  ? 'Dedicated workspace for Salon Owners & Barbers. Manage queues, shifts, catalogs & analytics.'
                                  : 'Discover nearby salons, book 15-min slots, join walk-ins & track your live queue.'),
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.82),
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                StaggeredEntrance(
                  index: 1,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              validator: Validators.email,
                              decoration: InputDecoration(
                                labelText: 'Email Address',
                                hintText: 'you@example.com',
                                prefixIcon: const Icon(Icons.mail_outline),
                                errorText: _serverFieldErrors['email'],
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passwordCtrl,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              validator: (v) =>
                                  Validators.password(v, min: 1),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                errorText: _serverFieldErrors['password'],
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
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () =>
                                    context.push('/forgot-password'),
                                child: const Text('Forgot Password?'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              onPressed: _submitting ? null : _submit,
                              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                              label: _submitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Sign In'),
                            ),
                            if (!flavor.isPartnerApp && !flavor.isAdminApp) ...[
                              const SizedBox(height: 12),
                              Text(
                                'Walk-in guest? Sign in with the email and password registered at the salon desk to track live queue turn & arrival alerts.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: AppColors.lightTextSecondary),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (flavor.allowsRegistration) ...[
                  const SizedBox(height: 18),
                  StaggeredEntrance(
                    index: 2,
                    child: Card(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    flavor.isPartnerApp
                                        ? 'Opening a Salon?'
                                        : 'New to KurlySaloon?',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    flavor.isPartnerApp
                                        ? 'Register as a Salon Owner (Barbers log in with Owner credentials).'
                                        : 'Create a free Customer account to book & track queues.',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            FilledButton.tonal(
                              onPressed: () => context.push('/register'),
                              child: const Text('Register'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
