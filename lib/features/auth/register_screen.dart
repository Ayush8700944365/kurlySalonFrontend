import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/data/repositories/auth_repository.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isSalonOwner = false;
  bool _obscure = true;
  bool _submitting = false;
  Map<String, String> _serverErrors = const {};

  @override
  void initState() {
    super.initState();
    final flavor = ref.read(appFlavorProvider);
    _isSalonOwner = flavor.isPartnerApp;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverErrors = const {});
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      final repo = ref.read(authRepositoryProvider);
      final res = _isSalonOwner
          ? await repo.registerSalonOwner(
              name: _nameCtrl.text,
              email: _emailCtrl.text,
              phone: _phoneCtrl.text,
              password: _passwordCtrl.text,
            )
          : await repo.registerCustomer(
              name: _nameCtrl.text,
              email: _emailCtrl.text,
              phone: _phoneCtrl.text,
              password: _passwordCtrl.text,
            );

      // Auto sign-in immediately for effortless onboarding!
      final session = await ref.read(authProvider.notifier).login(
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          );

      if (!mounted) return;
      AppSnackbar.showSuccess(context, res.message);
      if (session.role.apiValue == 'SALON_OWNER') {
        context.go('/owner/dashboard');
      } else {
        context.go('/explore');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.validationErrors.isNotEmpty) {
        setState(() => _serverErrors = e.validationErrors);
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
    final flavor = ref.watch(appFlavorProvider);
    final showRoleToggle =
        flavor.allowsCustomerRegistration && flavor.allowsOwnerRegistration;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          flavor.isPartnerApp ? 'Partner Registration' : 'Create Account',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: ResponsiveContainer(
            maxWidth: 540,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 60,
                      height: 60,
                      color: AppColors.primary,
                      child: Image.asset(
                        'assets/images/kurly_logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.content_cut_rounded,
                          color: AppColors.secondaryLight,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (showRoleToggle) ...[
                  StaggeredEntrance(
                    index: 0,
                    child: SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          icon: Icon(Icons.person_outline_rounded),
                          label: Text('Customer'),
                        ),
                        ButtonSegment(
                          value: true,
                          icon: Icon(Icons.storefront_outlined),
                          label: Text('Salon Owner'),
                        ),
                      ],
                      selected: {_isSalonOwner},
                      onSelectionChanged: (s) =>
                          setState(() => _isSalonOwner = s.first),
                    ),
                  ),
                  const SizedBox(height: 16),
                ] else if (flavor.isPartnerApp) ...[
                  Card(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.45),
                    child: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Barbers & stylists receive login credentials from their Salon Owner and sign in directly on the login screen.',
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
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
                            Text(
                              _isSalonOwner
                                  ? 'Open a partner studio.'
                                  : 'Create an account.',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.6,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isSalonOwner
                                  ? 'Manage salons, branches, services, barbers, walk-ins & analytics.'
                                  : 'Discover salons, book slots, track live queues & pay seamlessly.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              controller: _nameCtrl,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              validator: (v) => Validators.requiredText(
                                v,
                                'Full name',
                                min: 2,
                                max: 50,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Full Name (2–50 chars)',
                                prefixIcon: const Icon(Icons.badge_outlined),
                                errorText: _serverErrors['name'],
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              validator: Validators.email,
                              decoration: InputDecoration(
                                labelText: 'Email Address',
                                prefixIcon: const Icon(Icons.mail_outline),
                                errorText: _serverErrors['email'],
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              maxLength: 10,
                              textInputAction: TextInputAction.next,
                              validator: Validators.tenDigitPhone,
                              decoration: InputDecoration(
                                labelText: 'Phone Number (10 digits)',
                                counterText: '',
                                prefixIcon: const Icon(Icons.phone_outlined),
                                errorText: _serverErrors['phone'],
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passwordCtrl,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              validator: (v) => Validators.password(v, min: 8),
                              decoration: InputDecoration(
                                labelText: 'Password (min 8 chars)',
                                prefixIcon: const Icon(Icons.lock_outline),
                                errorText: _serverErrors['password'],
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
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: _submitting ? null : _submit,
                              child: _submitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _isSalonOwner
                                          ? 'Register as Salon Owner'
                                          : 'Create Customer Account',
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
