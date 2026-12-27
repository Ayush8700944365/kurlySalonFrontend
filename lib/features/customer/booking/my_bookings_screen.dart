import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/payment_review_repository.dart';
import 'package:kurly_saloon/data/repositories/public_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:kurly_saloon/features/customer/booking/my_bookings_provider.dart';

class MyBookingsScreen extends ConsumerWidget {
  const MyBookingsScreen({super.key});

  Future<void> _handleCheckIn(
    BuildContext context,
    WidgetRef ref,
    BookingModel b,
  ) async {
    try {
      await ref.read(myBookingsProvider.notifier).checkIn(b.id);
      if (context.mounted) {
        AppSnackbar.showSuccess(context, 'Checked in! Joined live chair queue.');
      }
    } catch (e) {
      if (context.mounted) AppSnackbar.showError(context, e);
    }
  }

  Future<void> _handleCancel(
    BuildContext context,
    WidgetRef ref,
    BookingModel b,
  ) async {
    final reasonCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Booking'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paid digital bookings are automatically refunded upon cancellation.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Cancellation Reason (required)',
                hintText: 'Running late / change of plan...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              if (reasonCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Cancel Booking'),
          ),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (confirm != true || reason.isEmpty) return;

    try {
      await ref.read(myBookingsProvider.notifier).cancel(b.id, reason);
      if (context.mounted) {
        AppSnackbar.showSuccess(context, 'Booking cancelled.');
      }
    } catch (e) {
      if (context.mounted) AppSnackbar.showError(context, e);
    }
  }

  Future<void> _handleReschedule(
    BuildContext context,
    WidgetRef ref,
    BookingModel b,
  ) async {
    var selectedDate = DateTime.now();
    List<TimeSlotModel> slots = [];
    TimeSlotModel? selectedSlot;
    bool loadingSlots = true;
    bool initialized = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Future<void> loadSlotsForDate(DateTime date) async {
            setModalState(() {
              loadingSlots = true;
              selectedSlot = null;
            });
            try {
              final res = await ref
                  .read(publicRepositoryProvider)
                  .getBranchSlots(
                    branchId: b.branchId,
                    barberProfileId: b.barberProfileId,
                    offeringId: b.offeringId,
                    date: date,
                  );
              final avail = res.slots.where((s) => s.available).toList();
              if (ctx.mounted) {
                setModalState(() {
                  slots = avail;
                  selectedSlot = avail.isNotEmpty ? avail.first : null;
                  loadingSlots = false;
                });
              }
            } catch (e) {
              if (ctx.mounted) {
                setModalState(() => loadingSlots = false);
                AppSnackbar.showError(ctx, e);
              }
            }
          }

          if (!initialized) {
            initialized = true;
            Future.microtask(() => loadSlotsForDate(selectedDate));
          }

          final today = DateTime.now();
          final days = List.generate(
            10,
            (i) => DateTime(today.year, today.month, today.day)
                .add(Duration(days: i)),
          );

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Reschedule Booking',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 54,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: days.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final d = days[i];
                      final isSel =
                          DateTimeUtils.isSameCalendarDay(d, selectedDate);
                      return ChoiceChip(
                        selected: isSel,
                        label: Text(
                          i == 0
                              ? 'Today'
                              : DateTimeUtils.displayShortDate(d),
                        ),
                        onSelected: (_) {
                          selectedDate = d;
                          loadSlotsForDate(d);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                if (loadingSlots)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (slots.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(14),
                    child: Text('No open slots on this date.'),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: slots
                            .map(
                              (s) => ChoiceChip(
                                selected:
                                    selectedSlot?.startTime == s.startTime,
                                label: Text(
                                  DateTimeUtils.formatTimeString(s.startTime),
                                ),
                                onSelected: (_) =>
                                    setModalState(() => selectedSlot = s),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: selectedSlot == null
                      ? null
                      : () async {
                          final hm = DateTimeUtils.parseHourMinute(
                            selectedSlot!.startTime,
                          );
                          if (hm == null) return;
                          final dt = DateTime(
                            selectedDate.year,
                            selectedDate.month,
                            selectedDate.day,
                            hm.hour,
                            hm.minute,
                          );
                          try {
                            await ref
                                .read(myBookingsProvider.notifier)
                                .reschedule(bookingId: b.id, newStart: dt);
                            if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                              AppSnackbar.showSuccess(
                                ctx,
                                'Booking rescheduled!',
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) AppSnackbar.showError(ctx, e);
                          }
                        },
                  child: const Text('Save New Time'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _handlePayment(
    BuildContext context,
    WidgetRef ref,
    BookingModel b,
  ) async {
    final repo = ref.read(paymentReviewRepositoryProvider);
    final existing = await repo.getPaymentForBooking(b.id);
    if (!context.mounted) return;

    var selectedMethod = existing?.paymentMethod ?? PaymentMethod.upi;
    final refCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(existing == null ? 'Complete Payment' : 'Payment Details'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Amount: ${CurrencyUtils.formatInr(existing?.amount ?? b.servicePrice)}',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              if (existing != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Status: ${existing.status.label} (${existing.paymentMethod.label})',
                ),
              ],
              if (existing == null ||
                  (existing.status == PaymentStatus.pending &&
                      existing.paymentMethod.isDigital)) ...[
                const SizedBox(height: 12),
                if (existing == null)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: PaymentMethod.values
                        .map(
                          (m) => ChoiceChip(
                            selected: selectedMethod == m,
                            label: Text(m.label),
                            onSelected: (_) =>
                                setDlgState(() => selectedMethod = m),
                          ),
                        )
                        .toList(),
                  ),
                const SizedBox(height: 12),
                if (selectedMethod.isDigital)
                  TextField(
                    controller: refCtrl,
                    decoration: const InputDecoration(
                      labelText: 'UTR / Provider Reference',
                      hintText: 'e.g. UPI-99887766',
                    ),
                  )
                else
                  const Text(
                    'Cash / Pay-at-Salon will be collected by the Salon Desk.',
                  ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            if (existing == null ||
                (existing.status == PaymentStatus.pending &&
                    selectedMethod.isDigital))
              FilledButton(
                onPressed: () async {
                  try {
                    var payment = existing ??
                        await repo.initiatePayment(
                          bookingId: b.id,
                          method: selectedMethod,
                          providerReference: refCtrl.text.trim(),
                        );
                    if (selectedMethod.isDigital &&
                        refCtrl.text.trim().isNotEmpty &&
                        payment.status != PaymentStatus.paid) {
                      payment = await repo.confirmDigitalPayment(
                        paymentId: payment.id,
                        providerReference: refCtrl.text.trim(),
                      );
                    }
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                      AppSnackbar.showSuccess(
                        ctx,
                        'Payment ${payment.status.label}',
                      );
                      ref.read(myBookingsProvider.notifier).refresh();
                    }
                  } catch (e) {
                    if (ctx.mounted) AppSnackbar.showError(ctx, e);
                  }
                },
                child: Text(
                  selectedMethod.isDigital ? 'Confirm Payment' : 'Save Intent',
                ),
              ),
          ],
        ),
      ),
    );
    refCtrl.dispose();
  }

  Future<void> _handleReview(
    BuildContext context,
    WidgetRef ref,
    BookingModel b,
  ) async {
    int rating = 5;
    final commentCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Rate Your Visit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    onPressed: () => setDlgState(() => rating = star),
                    icon: Icon(
                      star <= rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: AppColors.secondary,
                      size: 32,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: commentCtrl,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Share your experience (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await ref.read(paymentReviewRepositoryProvider).submitReview(
                        bookingId: b.id,
                        rating: rating,
                        comment: commentCtrl.text,
                      );
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    AppSnackbar.showSuccess(ctx, 'Thank you for your review!');
                  }
                } catch (e) {
                  if (ctx.mounted) AppSnackbar.showError(ctx, e);
                }
              },
              child: const Text('Submit Review'),
            ),
          ],
        ),
      ),
    );
    commentCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Bookings')),
        body: EmptyStateView(
          icon: Icons.lock_person_outlined,
          title: 'Sign In to Manage Bookings',
          subtitle:
              'Track appointments, check in to the chair queue, reschedule, and review salons.',
          actionLabel: 'Sign In',
          onAction: () => context.go('/login'),
        ),
      );
    }

    final state = ref.watch(myBookingsProvider);
    final resp = Responsive.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        actions: const [NotificationBellButton()],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: resp.horizontalPadding,
              vertical: 8,
            ),
            child: Row(
              children: [
                FilterChip(
                  selected: state.filterStatus == null && !state.onlyActive,
                  label: const Text('All'),
                  onSelected: (_) =>
                      ref.read(myBookingsProvider.notifier).setFilter(),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  selected: state.onlyActive,
                  label: const Text('Active'),
                  onSelected: (_) => ref
                      .read(myBookingsProvider.notifier)
                      .setFilter(onlyActive: true),
                ),
                const SizedBox(width: 8),
                ...[
                  BookingStatus.confirmed,
                  BookingStatus.completed,
                  BookingStatus.cancelled,
                ].map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: state.filterStatus == s,
                      label: Text(s.label),
                      onSelected: (_) => ref
                          .read(myBookingsProvider.notifier)
                          .setFilter(status: s),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(myBookingsProvider.notifier).refresh(),
              child: Builder(
                builder: (context) {
                  if (state.isLoading && state.bookings.isEmpty) {
                    return const ResponsiveContainer(
                      padding: EdgeInsets.all(16),
                      child: ShimmerListPlaceholder(count: 4, height: 152),
                    );
                  }
                  if (state.error != null && state.bookings.isEmpty) {
                    return ErrorStateView(
                      error: state.error!,
                      onRetry: () =>
                          ref.read(myBookingsProvider.notifier).refresh(),
                    );
                  }
                  if (state.bookings.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.event_note_outlined,
                      title: 'No Bookings Found',
                      subtitle:
                          'Explore nearby salons and book your next haircut or grooming session.',
                      actionLabel: 'Explore Salons',
                      onAction: () => context.go('/explore'),
                    );
                  }

                  return ResponsiveContainer(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount:
                          state.bookings.length + (state.hasNext ? 1 : 0),
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (index >= state.bookings.length) {
                          return Center(
                            child: OutlinedButton(
                              onPressed: () => ref
                                  .read(myBookingsProvider.notifier)
                                  .loadMore(),
                              child: const Text('Load More'),
                            ),
                          );
                        }
                        final b = state.bookings[index];
                        final statusColor = bookingStatusColor(b.status);
                        return StaggeredEntrance(
                          index: index,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          b.serviceName ?? 'Salon Service',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                      StatusPill(
                                        label: b.status.label,
                                        color: statusColor,
                                        pulse: b.status ==
                                                BookingStatus.checkedIn ||
                                            b.status ==
                                                BookingStatus.inProgress,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${b.salonName ?? 'Salon'} • ${b.branchName ?? ''} • Ref: ${b.bookingReference}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      const Icon(Icons.person_outline,
                                          size: 16),
                                      const SizedBox(width: 6),
                                      Text(b.barberName ?? 'Stylist'),
                                      const Spacer(),
                                      Text(
                                        CurrencyUtils.formatInr(b.servicePrice),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.schedule_rounded,
                                          size: 16),
                                      const SizedBox(width: 6),
                                      Text(
                                        DateTimeUtils.displayDateTime(
                                          b.scheduledStartAt,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        b.bookingType.label,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      if (b.status == BookingStatus.confirmed)
                                        FilledButton.icon(
                                          onPressed: () =>
                                              _handleCheckIn(context, ref, b),
                                          icon: const Icon(
                                            Icons.how_to_reg_rounded,
                                            size: 17,
                                          ),
                                          label: const Text('Check In'),
                                        ),
                                      if (b.status == BookingStatus.confirmed ||
                                          b.status == BookingStatus.checkedIn)
                                        OutlinedButton.icon(
                                          onPressed: () => context.push(
                                            '/qr-scanner',
                                            extra: b,
                                          ),
                                          icon: const Icon(
                                            Icons.qr_code_scanner_rounded,
                                            size: 17,
                                          ),
                                          label: const Text('Scan QR'),
                                        ),
                                      if (b.status == BookingStatus.checkedIn ||
                                          b.status == BookingStatus.inProgress)
                                        FilledButton.icon(
                                          onPressed: () => context.push(
                                            '/queue/${b.id}',
                                          ),
                                          icon: const Icon(
                                            Icons.radar_rounded,
                                            size: 17,
                                          ),
                                          label: const Text('Track Queue'),
                                        ),
                                      if (b.status == BookingStatus.pending ||
                                          b.status == BookingStatus.confirmed) ...[
                                        OutlinedButton(
                                          onPressed: () =>
                                              _handleReschedule(context, ref, b),
                                          child: const Text('Reschedule'),
                                        ),
                                        OutlinedButton(
                                          onPressed: () =>
                                              _handleCancel(context, ref, b),
                                          child: const Text('Cancel'),
                                        ),
                                      ],
                                      if (b.status != BookingStatus.cancelled &&
                                          b.status != BookingStatus.rejected)
                                        OutlinedButton.icon(
                                          onPressed: () =>
                                              _handlePayment(context, ref, b),
                                          icon: const Icon(
                                            Icons.payments_outlined,
                                            size: 16,
                                          ),
                                          label: const Text('Payment'),
                                        ),
                                      if (b.status == BookingStatus.completed)
                                        FilledButton.tonalIcon(
                                          onPressed: () =>
                                              _handleReview(context, ref, b),
                                          icon: const Icon(
                                            Icons.star_rate_rounded,
                                            size: 18,
                                          ),
                                          label: const Text('Rate & Review'),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
