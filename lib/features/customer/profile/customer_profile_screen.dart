import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/core/widgets/salon_avatar_image.dart';
import 'package:kurly_saloon/core/widgets/server_config_sheet.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/auth_repository.dart';
import 'package:kurly_saloon/data/repositories/payment_review_repository.dart';
import 'package:kurly_saloon/domain/models/customer_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:kurly_saloon/features/common/static_info_screens.dart';
import 'package:kurly_saloon/features/customer/profile/customer_profile_provider.dart';

class CustomerProfileScreen extends ConsumerStatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  ConsumerState<CustomerProfileScreen> createState() =>
      _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends ConsumerState<CustomerProfileScreen> {
  Future<void> _openEditProfileDialog(CustomerProfileModel? existing) async {
    final formKey = GlobalKey<FormState>();
    String gender = existing?.gender ?? 'Prefer not to say';
    DateTime? dob = existing?.dateOfBirth;
    final imgCtrl =
        TextEditingController(text: existing?.profileImageUrl ?? '');
    final addrCtrl = TextEditingController(text: existing?.addressLine ?? '');
    final cityCtrl = TextEditingController(text: existing?.city ?? '');
    final stateCtrl = TextEditingController(text: existing?.state ?? '');
    final pinCtrl = TextEditingController(text: existing?.pincode ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final inset = MediaQuery.viewInsetsOf(ctx).bottom;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 4, 20, inset + 24),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? 'Complete Your Profile' : 'Edit Profile',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: const [
                      'Male',
                      'Female',
                      'Non-Binary',
                      'Prefer not to say',
                    ].contains(gender)
                        ? gender
                        : 'Prefer not to say',
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: const [
                      DropdownMenuItem(value: 'Male', child: Text('Male')),
                      DropdownMenuItem(value: 'Female', child: Text('Female')),
                      DropdownMenuItem(
                          value: 'Non-Binary', child: Text('Non-Binary')),
                      DropdownMenuItem(
                          value: 'Prefer not to say',
                          child: Text('Prefer not to say')),
                    ],
                    onChanged: (v) =>
                        setModalState(() => gender = v ?? 'Prefer not to say'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: dob ?? DateTime(1998, 1, 1),
                        firstDate: DateTime(1930),
                        lastDate: DateTime.now().subtract(
                          const Duration(days: 365 * 10),
                        ),
                      );
                      if (picked != null) {
                        setModalState(() => dob = picked);
                      }
                    },
                    icon: const Icon(Icons.cake_outlined),
                    label: Text(
                      dob == null
                          ? 'Select Date of Birth (optional)'
                          : 'DOB: ${DateTimeUtils.displayDate(dob)}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: imgCtrl,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Profile Photo URL (optional)',
                      hintText: 'https://...',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: addrCtrl,
                    maxLength: 250,
                    decoration:
                        const InputDecoration(labelText: 'Address Line'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: cityCtrl,
                          maxLength: 100,
                          decoration: const InputDecoration(
                            labelText: 'City',
                            counterText: '',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: stateCtrl,
                          maxLength: 100,
                          decoration: const InputDecoration(
                            labelText: 'State',
                            counterText: '',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: pinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    validator: (v) =>
                        Validators.pincode(v, allowEmpty: true),
                    decoration: const InputDecoration(
                      labelText: 'Pincode (6 digits)',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      try {
                        await ref.read(customerProfileProvider.notifier).save(
                              CustomerProfileModel(
                                gender: gender,
                                dateOfBirth: dob,
                                profileImageUrl: imgCtrl.text,
                                addressLine: addrCtrl.text,
                                city: cityCtrl.text,
                                state: stateCtrl.text,
                                pincode: pinCtrl.text,
                              ),
                            );
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                          AppSnackbar.showSuccess(ctx, 'Profile updated!');
                        }
                      } catch (e) {
                        if (ctx.mounted) AppSnackbar.showError(ctx, e);
                      }
                    },
                    child: const Text('Save Profile'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    imgCtrl.dispose();
    addrCtrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    pinCtrl.dispose();
  }

  Future<void> _openChangePasswordDialog() async {
    final formKey = GlobalKey<FormState>();
    final currCtrl = TextEditingController();
    final nextCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Changing your password revokes active sessions on all devices.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: currCtrl,
                obscureText: true,
                validator: (v) => Validators.password(v, min: 1),
                decoration:
                    const InputDecoration(labelText: 'Current Password'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: nextCtrl,
                obscureText: true,
                validator: (v) => Validators.password(v, min: 8, max: 100),
                decoration:
                    const InputDecoration(labelText: 'New Password (8–100)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final msg = await ref
                    .read(authRepositoryProvider)
                    .changePassword(
                      currentPassword: currCtrl.text,
                      newPassword: nextCtrl.text,
                    );
                await ref.read(authProvider.notifier).forceClearLocal();
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                AppSnackbar.showSuccess(ctx, '$msg Please sign in again.');
                ctx.go('/login');
              } catch (e) {
                if (ctx.mounted) AppSnackbar.showError(ctx, e);
              }
            },
            child: const Text('Update Password'),
          ),
        ],
      ),
    );
    currCtrl.dispose();
    nextCtrl.dispose();
  }

  Future<void> _showMyPayments() async {
    try {
      final list =
          await ref.read(paymentReviewRepositoryProvider).getMyPayments();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => list.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No payment records yet.')),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(18),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final p = list[i];
                  return Card(
                    child: ListTile(
                      title: Text(
                        '${CurrencyUtils.formatInr(p.amount)} • ${p.paymentMethod.label}',
                      ),
                      subtitle: Text(
                        'Ref: ${p.transactionReference ?? p.bookingReference ?? p.bookingId}',
                      ),
                      trailing: StatusPill(
                        label: p.status.label,
                        color: paymentStatusColor(p.status),
                      ),
                    ),
                  );
                },
              ),
      );
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  Future<void> _showMyReviews() async {
    try {
      final list =
          await ref.read(paymentReviewRepositoryProvider).getMyReviews();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => list.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No reviews submitted yet.')),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(18),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final r = list[i];
                  return Card(
                    child: ListTile(
                      title: Text('${r.rating} ★ Review'),
                      subtitle: Text(r.comment ?? 'No comment'),
                      trailing: Text(DateTimeUtils.relativeTime(r.createdAt)),
                    ),
                  );
                },
              ),
      );
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final config = ref.watch(appConfigProvider);
    final profileState = ref.watch(customerProfileProvider);
    final cs = Theme.of(context).colorScheme;

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account')),
        body: ResponsiveContainer(
          maxWidth: 560,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 20),
            children: [
              EmptyStateView(
                icon: Icons.person_outline_rounded,
                title: 'Guest Mode Active',
                subtitle:
                    'Sign in or create a free account to book appointments, save your profile, and track queues.',
                actionLabel: 'Sign In / Register',
                onAction: () => context.go('/login'),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Dark Mode'),
                      secondary: const Icon(Icons.dark_mode_outlined),
                      value: config.isDarkMode,
                      onChanged: (v) =>
                          ref.read(appConfigProvider.notifier).toggleDarkMode(v),
                    ),
                    ListTile(
                      leading: const Icon(Icons.dns_outlined),
                      title: const Text('Backend Server URL'),
                      subtitle: Text(config.baseUrl),
                      onTap: () => showServerConfigSheet(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final session = auth.session!;
    final p = profileState.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Settings'),
        actions: const [NotificationBellButton()],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(customerProfileProvider.notifier).load(),
        child: ResponsiveContainer(
          maxWidth: 680,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 14),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      SalonAvatarImage(
                        name: session.name,
                        imageUrl: p?.profileImageUrl,
                        size: 64,
                        isCircle: true,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(session.name,
                                style: Theme.of(context).textTheme.titleLarge),
                            Text(session.email,
                                style: Theme.of(context).textTheme.bodyMedium),
                            const SizedBox(height: 6),
                            StatusPill(
                              label: session.role.label,
                              color: cs.primary,
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Edit Profile',
                        onPressed: () => _openEditProfileDialog(p),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                ),
              ),
              if (profileState.isIncomplete) ...[
                const SizedBox(height: 12),
                Card(
                  color: AppColors.secondary.withValues(alpha: 0.14),
                  child: ListTile(
                    leading: const Icon(
                      Icons.account_circle_outlined,
                      color: AppColors.secondary,
                    ),
                    title: const Text('Complete Your Customer Profile'),
                    subtitle: const Text(
                      'Add your address, city, and pincode for faster bookings.',
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () => _openEditProfileDialog(null),
                      child: const Text('Setup'),
                    ),
                  ),
                ),
              ] else if (p != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Saved Details',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        if (p.gender != null) Text('Gender: ${p.gender}'),
                        if (p.dateOfBirth != null)
                          Text('DOB: ${DateTimeUtils.displayDate(p.dateOfBirth)}'),
                        if ((p.addressLine ?? '').isNotEmpty ||
                            (p.city ?? '').isNotEmpty)
                          Text(
                            'Address: ${[p.addressLine, p.city, p.state, p.pincode].where((s) => s != null && s.isNotEmpty).join(', ')}',
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.account_balance_wallet_outlined),
                      title: const Text('Wallet & KurlySaloon Coins'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/wallet'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.local_offer_outlined),
                      title: const Text('Offers & Coupons'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/offers'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.qr_code_scanner_rounded),
                      title: const Text('Scan Barber Session QR'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/qr-scanner'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.notifications_outlined),
                      title: const Text('Notifications Center'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/notifications'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: const Text('My Payment History'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _showMyPayments,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.star_outline_rounded),
                      title: const Text('My Submitted Reviews'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _showMyReviews,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.dark_mode_outlined),
                      title: const Text('Dark Mode'),
                      value: config.isDarkMode,
                      onChanged: (v) =>
                          ref.read(appConfigProvider.notifier).toggleDarkMode(v),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.verified_user_outlined),
                      title: const Text('Account Verification'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/verify-account'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: const Text('Settings & Alert Preferences'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.dns_outlined),
                      title: const Text('Backend Server URL'),
                      subtitle: Text(config.baseUrl),
                      onTap: () => showServerConfigSheet(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.lock_reset_rounded),
                      title: const Text('Change Password'),
                      onTap: _openChangePasswordDialog,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.support_agent_outlined),
                      title: const Text('Help & Support'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/help-support'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.privacy_tip_outlined),
                      title: const Text('Privacy Policy & Terms'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/privacy-policy'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.logout_rounded,
                          color: AppColors.error),
                      title: const Text(
                        'Logout',
                        style: TextStyle(
                          color: AppColors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () => showLogoutConfirmationDialog(context, ref),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
