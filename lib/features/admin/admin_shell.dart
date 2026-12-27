import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/core/widgets/role_workspace_shell.dart';
import 'package:kurly_saloon/features/notifications/notifications_provider.dart';

List<Widget> buildAdminAppBarActions(BuildContext context) {
  return [
    const NotificationBellButton(),
    IconButton(
      tooltip: 'Admin Account & Settings',
      onPressed: () => context.push('/admin/account'),
      icon: const Icon(Icons.admin_panel_settings_outlined),
    ),
  ];
}

class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider);
    return RoleWorkspaceShell(
      navigationShell: navigationShell,
      brandLabel: 'Admin Portal',
      railTrailing: Expanded(
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
            child: InkWell(
              onTap: () => context.push('/admin/account'),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Badge(
                      isLabelVisible: unread > 0,
                      label: Text('$unread'),
                      child: const Icon(
                        Icons.admin_panel_settings_rounded,
                        size: 22,
                      ),
                    ),
                    if (MediaQuery.sizeOf(context).width >= 1440) ...[
                      const SizedBox(width: 10),
                      const Flexible(
                        child: Text(
                          'Account',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      destinations: const [
        ShellDestination(
          icon: Icons.analytics_outlined,
          selectedIcon: Icons.analytics_rounded,
          label: 'Platform',
        ),
        ShellDestination(
          icon: Icons.verified_outlined,
          selectedIcon: Icons.verified_rounded,
          label: 'Salons',
        ),
        ShellDestination(
          icon: Icons.local_offer_outlined,
          selectedIcon: Icons.local_offer_rounded,
          label: 'Offers',
        ),
        ShellDestination(
          icon: Icons.account_balance_wallet_outlined,
          selectedIcon: Icons.account_balance_wallet_rounded,
          label: 'Finance',
        ),
        ShellDestination(
          icon: Icons.group_outlined,
          selectedIcon: Icons.group_rounded,
          label: 'Users',
        ),
      ],
    );
  }
}
