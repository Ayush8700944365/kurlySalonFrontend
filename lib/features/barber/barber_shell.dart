import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/widgets/role_workspace_shell.dart';
import 'package:kurly_saloon/features/notifications/notifications_provider.dart';

class BarberShell extends ConsumerWidget {
  const BarberShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider);
    return RoleWorkspaceShell(
      navigationShell: navigationShell,
      destinations: [
        const ShellDestination(
          icon: Icons.content_cut_outlined,
          selectedIcon: Icons.content_cut_rounded,
          label: 'Shift & Queue',
        ),
        const ShellDestination(
          icon: Icons.history_rounded,
          selectedIcon: Icons.history_rounded,
          label: 'Bookings',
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
