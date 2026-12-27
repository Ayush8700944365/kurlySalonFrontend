import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/notification_models.dart';
import 'package:kurly_saloon/features/notifications/notifications_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

enum _NotifFilter { all, unread, bookings, payments, salon }

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  _NotifFilter _filter = _NotifFilter.all;

  IconData _iconForType(NotificationType type) {
    return switch (type) {
      NotificationType.bookingCreated ||
      NotificationType.bookingRescheduled =>
        Icons.event_note_rounded,
      NotificationType.bookingApproved ||
      NotificationType.bookingCompleted =>
        Icons.check_circle_outline_rounded,
      NotificationType.bookingCheckedIn ||
      NotificationType.bookingStarted =>
        Icons.content_cut_rounded,
      NotificationType.bookingRejected ||
      NotificationType.bookingCancelled ||
      NotificationType.bookingNoShow =>
        Icons.event_busy_rounded,
      NotificationType.paymentReceived ||
      NotificationType.paymentRefunded =>
        Icons.payments_outlined,
      NotificationType.salonStatusUpdated => Icons.storefront_rounded,
      NotificationType.reviewReceived => Icons.star_rate_rounded,
    };
  }

  List<NotificationModel> _applyFilter(List<NotificationModel> items) {
    return switch (_filter) {
      _NotifFilter.all => items,
      _NotifFilter.unread => items.where((n) => !n.isRead).toList(),
      _NotifFilter.bookings => items
          .where((n) =>
              n.type != NotificationType.paymentReceived &&
              n.type != NotificationType.paymentRefunded &&
              n.type != NotificationType.salonStatusUpdated &&
              n.type != NotificationType.reviewReceived)
          .toList(),
      _NotifFilter.payments => items
          .where((n) =>
              n.type == NotificationType.paymentReceived ||
              n.type == NotificationType.paymentRefunded)
          .toList(),
      _NotifFilter.salon => items
          .where((n) =>
              n.type == NotificationType.salonStatusUpdated ||
              n.type == NotificationType.reviewReceived)
          .toList(),
    };
  }

  Future<void> _openDetails(NotificationModel item) async {
    if (!item.isRead) {
      await ref.read(notificationsProvider.notifier).markRead(item.id);
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                StatusPill(
                  label: item.type.label,
                  color: AppColors.primary,
                  icon: _iconForType(item.type),
                ),
                const Spacer(),
                Text(
                  DateTimeUtils.displayDateTime(item.createdAt),
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(item.title, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(item.message, style: Theme.of(ctx).textTheme.bodyMedium),
            if (item.referenceId != null && item.referenceId!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Reference ID: ${item.referenceId}',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);
    final cs = Theme.of(context).colorScheme;
    final filtered = _applyFilter(state.items);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Center'),
        actions: [
          if (state.items.any((n) => !n.isRead))
            TextButton.icon(
              onPressed: () async {
                try {
                  await ref
                      .read(notificationsProvider.notifier)
                      .markAllRead();
                  if (context.mounted) {
                    AppSnackbar.showSuccess(
                      context,
                      'All notifications marked as read',
                    );
                  }
                } catch (e) {
                  if (context.mounted) AppSnackbar.showError(context, e);
                }
              },
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Mark all'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(notificationsProvider.notifier).loadInitial(),
        child: Builder(
          builder: (context) {
            if (state.isLoading && state.items.isEmpty) {
              return const ResponsiveContainer(
                padding: EdgeInsets.all(16),
                child: ShimmerListPlaceholder(count: 5, height: 92),
              );
            }
            if (state.error != null && state.items.isEmpty) {
              return ErrorStateView(
                error: state.error!,
                onRetry: () =>
                    ref.read(notificationsProvider.notifier).loadInitial(),
              );
            }
            if (state.items.isEmpty) {
              return const EmptyStateView(
                icon: Icons.notifications_none_rounded,
                title: 'All Caught Up',
                subtitle:
                    'Booking approvals, live queue updates, payments, offers, and partner notifications will appear here.',
              );
            }

            return ResponsiveContainer(
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final entry in const [
                          (_NotifFilter.all, 'All'),
                          (_NotifFilter.unread, 'Unread'),
                          (_NotifFilter.bookings, 'Bookings & Queue'),
                          (_NotifFilter.payments, 'Payments & Wallet'),
                          (_NotifFilter.salon, 'Salon & Reviews'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: _filter == entry.$1,
                              label: Text(entry.$2),
                              onSelected: (_) =>
                                  setState(() => _filter = entry.$1),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? EmptyStateView(
                            icon: Icons.filter_list_off_rounded,
                            title: 'No matching alerts',
                            subtitle: 'Switch filters to view all notifications.',
                            actionLabel: 'Show All',
                            onAction: () =>
                                setState(() => _filter = _NotifFilter.all),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            itemCount:
                                filtered.length + (state.hasNext ? 1 : 0),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              if (index >= filtered.length) {
                                return Center(
                                  child: OutlinedButton(
                                    onPressed: () => ref
                                        .read(notificationsProvider.notifier)
                                        .loadMore(),
                                    child:
                                        const Text('Load older notifications'),
                                  ),
                                );
                              }
                              final item = filtered[index];
                              return StaggeredEntrance(
                                index: index,
                                child: Card(
                                  color: item.isRead
                                      ? null
                                      : cs.primaryContainer
                                          .withValues(alpha: 0.3),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          cs.primary.withValues(alpha: 0.12),
                                      child: Icon(
                                        _iconForType(item.type),
                                        color: cs.primary,
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.title,
                                            style: TextStyle(
                                              fontWeight: item.isRead
                                                  ? FontWeight.w600
                                                  : FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        if (!item.isRead)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: cs.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 4),
                                        Text(
                                          item.message,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          '${item.type.label} • ${DateTimeUtils.relativeTime(item.createdAt)}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                    onTap: () => _openDetails(item),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
