import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:kurly_saloon/core/services/local_notification_service.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/server_config_sheet.dart';
import 'package:kurly_saloon/data/repositories/notification_repository.dart';
import 'package:kurly_saloon/domain/models/service_session_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';

Future<bool> showLogoutConfirmationDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.logout_rounded, color: AppColors.error),
      ),
      title: const Text('Sign out of KurlySaloon?'),
      content: const Text(
        'Your current session tokens on this device will be cleared safely. You can sign back in anytime.',
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Stay Signed In'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Sign Out'),
        ),
      ],
    ),
  );
  if (confirmed == true) {
    await ref.read(authProvider.notifier).logout();
    if (context.mounted) {
      context.go('/login');
    }
    return true;
  }
  return false;
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _updateNotifPrefs(
    WidgetRef ref,
    NotificationPreferences next,
  ) async {
    await ref.read(notificationPreferencesProvider.notifier).update(next);
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) return;
    try {
      await ref.read(notificationRepositoryProvider).updatePreferences(
            RemoteNotificationPrefsModel(
              pushEnabled: next.barberReadyAlerts || next.leaveNowAlerts,
              inAppEnabled: true,
              queueRemindersEnabled: next.turnApproaching,
              departureRemindersEnabled: next.leaveNowAlerts,
              promotionalOffersEnabled: next.offerAndWalletAlerts,
            ),
          );
    } catch (_) {
      // Remote prefs endpoint is optional; local preferences always persist
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final flavor = ref.watch(appFlavorProvider);
    final notifPrefs = ref.watch(notificationPreferencesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 680,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            children: [
              AppFormSection(
                title: 'Appearance & Connectivity',
                subtitle: 'Display mode and Spring Boot backend URL',
                icon: Icons.tune_rounded,
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Dark Appearance'),
                    subtitle: const Text('Switch between light and charcoal themes'),
                    value: config.isDarkMode,
                    onChanged: (v) =>
                        ref.read(appConfigProvider.notifier).toggleDarkMode(v),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.dns_outlined),
                    title: const Text('Backend API Endpoint'),
                    subtitle: Text(
                      config.baseUrl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showServerConfigSheet(context),
                  ),
                  const Divider(),
                  AppKeyValueRow(
                    label: 'App Edition',
                    value: flavor.appTitle,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppFormSection(
                title: 'Smart Queue & Notification Alerts',
                subtitle:
                    'Deduplicated local reminders based on ETA and queue position',
                icon: Icons.notifications_active_outlined,
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Turn Approaching Alerts'),
                    subtitle:
                        const Text('Notify when 1-2 customers remain ahead'),
                    value: notifPrefs.turnApproaching,
                    onChanged: (v) => _updateNotifPrefs(
                      ref,
                      notifPrefs.copyWith(turnApproaching: v),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Leave Now Travel Reminders'),
                    subtitle: const Text(
                        'Combines live queue wait with travel ETA buffer (up to 3 escalating reminders)'),
                    value: notifPrefs.leaveNowAlerts,
                    onChanged: (v) => _updateNotifPrefs(
                      ref,
                      notifPrefs.copyWith(leaveNowAlerts: v),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Barber Ready Notifications'),
                    subtitle:
                        const Text('Alert immediately when your chair is ready'),
                    value: notifPrefs.barberReadyAlerts,
                    onChanged: (v) => _updateNotifPrefs(
                      ref,
                      notifPrefs.copyWith(barberReadyAlerts: v),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Offers & Wallet Updates'),
                    subtitle: const Text('Salon promotions, rewards & receipts'),
                    value: notifPrefs.offerAndWalletAlerts,
                    onChanged: (v) => _updateNotifPrefs(
                      ref,
                      notifPrefs.copyWith(offerAndWalletAlerts: v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Arrival Buffer Before Turn',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DropdownButton<int>(
                        value: notifPrefs.leadBufferMinutes,
                        items: const [5, 10, 15, 20]
                            .map(
                              (m) => DropdownMenuItem<int>(
                                value: m,
                                child: Text('$m min'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            ref
                                .read(notificationPreferencesProvider.notifier)
                                .update(notifPrefs.copyWith(leadBufferMinutes: v));
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final granted = await ref
                            .read(localNotificationServiceProvider)
                            .requestPermission();
                        if (context.mounted) {
                          AppSnackbar.showSuccess(
                            context,
                            granted
                                ? 'Notification permission active.'
                                : 'Notification permission not granted yet.',
                          );
                        }
                      },
                      icon: const Icon(Icons.security_rounded, size: 18),
                      label: const Text('Enable Device Notification Permission'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppFormSection(
                title: 'Legal & Assistance',
                icon: Icons.gavel_outlined,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy Policy'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/privacy-policy'),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.description_outlined),
                    title: const Text('Terms & Conditions'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/terms'),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.support_agent_outlined),
                    title: const Text('Help & Support'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/help-support'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: const SafeArea(
        child: ResponsiveContainer(
          maxWidth: 720,
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppFormSection(
                  title: 'Data We Collect',
                  icon: Icons.shield_outlined,
                  children: [
                    Text(
                      'KurlySaloon collects account details (name, email, phone), salon booking records, and optional GPS coordinates solely to compute distance, estimated arrival time, and queue turn accuracy.',
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.md),
                AppFormSection(
                  title: 'Security & Token Storage',
                  icon: Icons.lock_outline_rounded,
                  children: [
                    Text(
                      'Authentication tokens are encrypted inside platform keystore storage and rotated automatically. Camera access is requested only when scanning a barber check-in QR code.',
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.md),
                AppFormSection(
                  title: 'Location & Notifications',
                  icon: Icons.location_on_outlined,
                  children: [
                    Text(
                      'Denied location or notification permissions never block core browsing or bookings; manual search and in-app queue polling remain available.',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms & Conditions')),
      body: const SafeArea(
        child: ResponsiveContainer(
          maxWidth: 720,
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppFormSection(
                  title: 'Bookings & Live Queues',
                  icon: Icons.event_available_outlined,
                  children: [
                    Text(
                      'Scheduled 15-minute slots and walk-in queue spots are subject to salon operating hours and barber availability. Please arrive prior to your suggested leave-now window.',
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.md),
                AppFormSection(
                  title: 'QR Check-In & Verification',
                  icon: Icons.qr_code_2_rounded,
                  children: [
                    Text(
                      'Session QR codes are time-limited and single-use to protect customers and stylists against duplicate or unauthorized session activation.',
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.md),
                AppFormSection(
                  title: 'Offers, Wallet & Refunds',
                  icon: Icons.account_balance_wallet_outlined,
                  children: [
                    Text(
                      'Promotional discounts, coin redemption caps, and wallet eligibility are validated by server policy at checkout.',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 720,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            children: [
              const AppFormSection(
                title: 'Quick Troubleshooting',
                icon: Icons.help_outline_rounded,
                children: [
                  _FaqTile(
                    q: 'How does the live queue and Leave Now ETA work?',
                    a: 'KurlySaloon combines your live queue position, estimated wait time, and travel duration from your device location to suggest when to depart.',
                  ),
                  Divider(),
                  _FaqTile(
                    q: 'What if a QR code says expired or already used?',
                    a: 'Ask your barber to refresh a dynamic single-use session QR from the Partner app. Each code expires after 5 minutes.',
                  ),
                  Divider(),
                  _FaqTile(
                    q: 'Why can’t the app reach my local Spring Boot server?',
                    a: 'Check Server Configuration: use 10.0.2.2:8080 on Android Emulator or 127.0.0.1:8080 with adb reverse on USB physical devices.',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppFormSection(
                title: 'Connection Diagnostics',
                icon: Icons.router_outlined,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => showServerConfigSheet(context),
                      icon: const Icon(Icons.dns_outlined),
                      label: const Text('Open Server Configuration & Ping'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.q, required this.a});

  final String q;
  final String a;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(q, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(a, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
