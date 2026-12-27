import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/network/connectivity_provider.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/core/widgets/salon_avatar_image.dart';
import 'package:kurly_saloon/core/widgets/server_config_sheet.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/auth_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:kurly_saloon/features/common/static_info_screens.dart';
import 'package:kurly_saloon/features/notifications/notifications_provider.dart';

class ShellDestination {
  const ShellDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badgeCount;
}

class RoleWorkspaceShell extends ConsumerStatefulWidget {
  const RoleWorkspaceShell({
    super.key,
    required this.navigationShell,
    required this.destinations,
    this.brandLabel = 'Partner Desk',
    this.railTrailing,
  });

  final StatefulNavigationShell navigationShell;
  final List<ShellDestination> destinations;
  final String brandLabel;
  final Widget? railTrailing;

  @override
  ConsumerState<RoleWorkspaceShell> createState() =>
      _RoleWorkspaceShellState();
}

class _RoleWorkspaceShellState extends ConsumerState<RoleWorkspaceShell>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(authProvider).isAuthenticated) {
      ref.read(unreadCountProvider.notifier).refresh();
    }
  }

  void _onSelect(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  Widget _badgeIcon(IconData icon, int count) {
    if (count <= 0) return Icon(icon);
    return Badge(
      label: Text(count > 99 ? '99+' : '$count'),
      child: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resp = Responsive.of(context);
    final isOffline = ref.watch(isOfflineProvider);

    return Scaffold(
      body: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: isOffline ? 34 : 0,
            color: AppColors.error,
            child: isOffline
                ? const SafeArea(
                    bottom: false,
                    child: Center(
                      child: Text(
                        'Offline — Check your internet connection',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: resp.useNavigationRail
                ? Row(
                    children: [
                      NavigationRail(
                        selectedIndex: widget.navigationShell.currentIndex,
                        onDestinationSelected: _onSelect,
                        extended: resp.isDesktop,
                        minExtendedWidth: 210,
                        labelType: resp.isDesktop
                            ? NavigationRailLabelType.none
                            : NavigationRailLabelType.all,
                        backgroundColor: Theme.of(context).cardColor,
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.asset(
                                  'assets/images/kurly_logo.png',
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      gradient: AppColors.brandHeroGradient,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.content_cut_rounded,
                                      color: AppColors.secondaryLight,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                              if (resp.isDesktop) ...[
                                const SizedBox(width: 10),
                                Text(
                                  widget.brandLabel,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        destinations: widget.destinations
                            .map(
                              (d) => NavigationRailDestination(
                                icon: _badgeIcon(d.icon, d.badgeCount),
                                selectedIcon:
                                    _badgeIcon(d.selectedIcon, d.badgeCount),
                                label: Text(d.label),
                              ),
                            )
                            .toList(),
                        trailing: widget.railTrailing,
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(child: widget.navigationShell),
                    ],
                  )
                : widget.navigationShell,
          ),
        ],
      ),
      bottomNavigationBar: resp.useNavigationRail
          ? null
          : NavigationBar(
              selectedIndex: widget.navigationShell.currentIndex,
              onDestinationSelected: _onSelect,
              destinations: widget.destinations
                  .map(
                    (d) => NavigationDestination(
                      icon: _badgeIcon(d.icon, d.badgeCount),
                      selectedIcon: _badgeIcon(d.selectedIcon, d.badgeCount),
                      label: d.label,
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class StaffAccountScreen extends ConsumerWidget {
  const StaffAccountScreen({super.key, this.title = 'Account & Settings'});

  final String title;

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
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
                final msg =
                    await ref.read(authRepositoryProvider).changePassword(
                          currentPassword: currCtrl.text,
                          newPassword: nextCtrl.text,
                        );
                await ref.read(authProvider.notifier).forceClearLocal();
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  AppSnackbar.showSuccess(ctx, '$msg Please sign in again.');
                  context.go('/login');
                }
              } catch (e) {
                if (ctx.mounted) AppSnackbar.showError(ctx, e);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
    currCtrl.dispose();
    nextCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final config = ref.watch(appConfigProvider);
    final session = auth.session;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: const [NotificationBellButton()],
      ),
      body: ResponsiveContainer(
        maxWidth: 640,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            if (session != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      SalonAvatarImage(
                        name: session.name,
                        size: 58,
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
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            if (session?.role == UserRole.salonOwner) ...[
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.local_offer_outlined),
                      title: const Text('Partner Offers & Coupons'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/owner/offers'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.account_balance_wallet_outlined),
                      title: const Text('Earnings & Payout Summary'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/owner/earnings'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: const Text('Notifications Center'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/notifications'),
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
                  SwitchListTile(
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Dark Mode'),
                    value: config.isDarkMode,
                    onChanged: (v) =>
                        ref.read(appConfigProvider.notifier).toggleDarkMode(v),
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
                    onTap: () => _changePassword(context, ref),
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
                    leading: const Icon(
                      Icons.logout_rounded,
                      color: AppColors.error,
                    ),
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
          ],
        ),
      ),
    );
  }
}
