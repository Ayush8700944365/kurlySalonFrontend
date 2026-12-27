import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/widgets/role_workspace_shell.dart';
import 'package:kurly_saloon/features/notifications/notifications_provider.dart';

class OwnerShell extends ConsumerWidget {
  const OwnerShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider);
    return RoleWorkspaceShell(
      navigationShell: navigationShell,
      destinations: [
        const ShellDestination(
          icon: Icons.insights_outlined,
          selectedIcon: Icons.insights_rounded,
          label: 'Dashboard',
        ),
        const ShellDestination(
          icon: Icons.point_of_sale_outlined,
          selectedIcon: Icons.point_of_sale_rounded,
          label: 'Front Desk',
        ),
        const ShellDestination(
          icon: Icons.design_services_outlined,
          selectedIcon: Icons.design_services_rounded,
          label: 'Catalog',
        ),
        const ShellDestination(
          icon: Icons.storefront_outlined,
          selectedIcon: Icons.storefront_rounded,
          label: 'Salons',
        ),
        ShellDestination(
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          label: 'Account',
          badgeCount: unread,
        ),
      ],
    );
  }
}
