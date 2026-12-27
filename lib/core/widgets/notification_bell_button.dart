import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:kurly_saloon/features/notifications/notifications_provider.dart';

class NotificationBellButton extends ConsumerWidget {
  const NotificationBellButton({super.key, this.lightIcon = false});

  final bool lightIcon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    if (!auth.isAuthenticated) {
      return const SizedBox.shrink();
    }

    final unread = ref.watch(unreadCountProvider);

    return IconButton(
      tooltip: 'Notifications',
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: Icon(
          unread > 0
              ? Icons.notifications_active_rounded
              : Icons.notifications_outlined,
          color: lightIcon ? Colors.white : null,
        ),
      ),
    );
  }
}
