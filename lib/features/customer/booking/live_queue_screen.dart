import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/constants/app_constants.dart';
import 'package:kurly_saloon/core/services/local_notification_service.dart';
import 'package:kurly_saloon/core/services/smart_eta_service.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/booking_repository.dart';
import 'package:kurly_saloon/data/repositories/notification_repository.dart';
import 'package:kurly_saloon/data/repositories/service_session_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/domain/models/service_session_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:kurly_saloon/features/customer/booking/my_bookings_provider.dart';
import 'package:kurly_saloon/features/customer/explore/explore_provider.dart';

class LiveQueueScreen extends ConsumerStatefulWidget {
  const LiveQueueScreen({super.key, this.bookingId});

  final String? bookingId;

  @override
  ConsumerState<LiveQueueScreen> createState() => _LiveQueueScreenState();
}

class _LiveQueueScreenState extends ConsumerState<LiveQueueScreen>
    with WidgetsBindingObserver {
  Timer? _pollTimer;
  bool _isResumed = true;
  bool _loading = false;
  CustomerQueueStatusResponse? _queueStatus;
  SmartQueueInfoModel? _smartQueue;
  ServiceSessionModel? _activeSession;
  List<ScheduledReminderModel> _reminders = const [];
  Object? _error;
  String? _activeBookingId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activeBookingId = widget.bookingId;
    _startPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isResumed = state == AppLifecycleState.resumed;
    if (_isResumed) {
      _fetchQueue();
    }
  }

  void _startPolling() {
    Future.microtask(_fetchQueue);
    _pollTimer = Timer.periodic(AppConstants.queuePollingInterval, (_) {
      if (_isResumed && mounted) {
        _fetchQueue(silent: true);
      }
    });
  }

  Future<void> _fetchQueue({bool silent = false}) async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) return;

    var targetId = _activeBookingId;
    if (targetId == null) {
      final bookings = ref.read(myBookingsProvider).bookings;
      final active = bookings.where((b) => b.status.isActive).toList();
      if (active.isNotEmpty) {
        active.sort((a, b) {
          final aChecked = a.status == BookingStatus.checkedIn ||
              a.status == BookingStatus.inProgress;
          final bChecked = b.status == BookingStatus.checkedIn ||
              b.status == BookingStatus.inProgress;
          if (aChecked != bChecked) return aChecked ? -1 : 1;
          return (a.scheduledStartAt ?? DateTime.now())
              .compareTo(b.scheduledStartAt ?? DateTime.now());
        });
        targetId = active.first.id;
      }
    }

    if (targetId == null) {
      if (mounted) {
        setState(() {
          _queueStatus = null;
          _loading = false;
        });
      }
      return;
    }

    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final bookingRepo = ref.read(bookingRepositoryProvider);
      SmartQueueInfoModel? smart;
      CustomerQueueStatusResponse res;
      try {
        smart = await bookingRepo.getSmartBookingQueue(targetId);
        res = CustomerQueueStatusResponse(
          bookingId: smart.bookingId.isNotEmpty ? smart.bookingId : targetId,
          bookingReference: smart.bookingReference,
          status: smart.status,
          queuePosition: smart.queuePosition,
          aheadCount: smart.aheadCount,
          estimatedWaitMinutes: smart.estimatedWaitMinutes,
          barberLiveStatus: smart.barberLiveStatus,
        );
      } catch (_) {
        res = await bookingRepo.getMyBookingQueue(targetId);
      }

      ServiceSessionModel? sessionMatch;
      try {
        final activeSessions = await ref
            .read(serviceSessionRepositoryProvider)
            .customerGetActiveSessions();
        for (final s in activeSessions) {
          if (s.bookingId == targetId) {
            sessionMatch = s;
            break;
          }
        }
        if (sessionMatch != null && sessionMatch.sessionId.isNotEmpty) {
          sessionMatch = await ref
              .read(serviceSessionRepositoryProvider)
              .customerGetSessionProgress(sessionMatch.sessionId);
        }
      } catch (_) {}

      List<ScheduledReminderModel> reminders = const [];
      try {
        reminders = await ref
            .read(notificationRepositoryProvider)
            .getScheduledBookingReminders(targetId);
      } catch (_) {}

      final eta = _computeEtaForBooking(targetId, res, smart: smart);
      if (eta != null) {
        final prefs = ref.read(notificationPreferencesProvider);
        await ref.read(localNotificationServiceProvider).evaluateQueueMilestones(
              queue: res,
              eta: eta,
              prefs: prefs,
            );
      }
      if (mounted) {
        setState(() {
          _activeBookingId = targetId;
          _queueStatus = res;
          _smartQueue = smart;
          _activeSession = sessionMatch;
          _reminders = reminders;
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted && !silent) {
        setState(() {
          _loading = false;
          _error = e;
        });
      }
    }
  }

  SmartEtaSummary? _computeEtaForBooking(
    String bookingId,
    CustomerQueueStatusResponse queue, {
    SmartQueueInfoModel? smart,
  }) {
    if (smart != null &&
        (smart.distanceKm != null || smart.suggestedLeaveAt != null)) {
      return SmartEtaSummary(
        distanceKm: smart.distanceKm,
        travelMinutes: smart.travelMinutes,
        queuePosition: smart.queuePosition,
        estimatedWaitMinutes: smart.estimatedWaitMinutes,
        estimatedBarberReadyAt: smart.estimatedBarberReadyAt ??
            DateTime.now().add(Duration(minutes: queue.estimatedWaitMinutes)),
        suggestedLeaveAt: smart.suggestedLeaveAt,
        shouldLeaveNow: smart.shouldLeaveNow,
      );
    }
    final bookings = ref.read(myBookingsProvider).bookings;
    BookingModel? booking;
    for (final b in bookings) {
      if (b.id == bookingId) {
        booking = b;
        break;
      }
    }
    final explore = ref.read(exploreProvider);
    double? distKm;
    if (booking?.salonId != null) {
      SalonModel? salon;
      for (final s in explore.salons) {
        if (s.id == booking!.salonId) {
          salon = s;
          break;
        }
      }
      if (salon != null) {
        if (salon.distanceKm != null) {
          distKm = salon.distanceKm;
        } else if (explore.filter.hasLocation &&
            salon.latitude != null &&
            salon.longitude != null) {
          distKm = SmartEtaService.calculateDistanceKm(
            explore.filter.lat!,
            explore.filter.lng!,
            salon.latitude!,
            salon.longitude!,
          );
        }
      }
    }
    final prefs = ref.read(notificationPreferencesProvider);
    return SmartEtaService.compute(
      distanceKm: distKm,
      estimatedWaitMinutes: queue.estimatedWaitMinutes,
      queuePosition: queue.queuePosition,
      leadBufferMinutes: prefs.leadBufferMinutes,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Live Queue')),
        body: EmptyStateView(
          icon: Icons.radar_rounded,
          title: 'Sign In for Live Queue',
          subtitle:
              'See your exact chair position, people ahead of you, and live wait timer.',
          actionLabel: 'Sign In',
          onAction: () => context.go('/login'),
        ),
      );
    }

    final bookingsState = ref.watch(myBookingsProvider);
    final activeBookings =
        bookingsState.bookings.where((b) => b.status.isActive).toList();
    final cs = Theme.of(context).colorScheme;
    final currentEta = (_queueStatus != null && _activeBookingId != null)
        ? _computeEtaForBooking(_activeBookingId!, _queueStatus!, smart: _smartQueue)
        : null;
    final escalationCount = _activeBookingId != null
        ? ref
            .read(localNotificationServiceProvider)
            .getLeaveEscalationCount(_activeBookingId!)
        : 0;
    BookingModel? activeBooking;
    if (_activeBookingId != null) {
      for (final b in activeBookings) {
        if (b.id == _activeBookingId) {
          activeBooking = b;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Queue Tracker'),
        actions: [
          IconButton(
            tooltip: 'Refresh Queue',
            onPressed: _fetchQueue,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchQueue,
        child: ResponsiveContainer(
          maxWidth: 680,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            children: [
              if (activeBookings.length > 1 && widget.bookingId == null) ...[
                Text('Active Bookings',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: activeBookings.map((b) {
                      final sel = b.id == _activeBookingId;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          selected: sel,
                          label: Text(
                            '${b.serviceName ?? 'Booking'} (${b.bookingReference})',
                          ),
                          onSelected: (_) {
                            setState(() => _activeBookingId = b.id);
                            _fetchQueue();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_loading && _queueStatus == null)
                const ShimmerCardSkeleton(height: 290)
              else if (_error != null && _queueStatus == null)
                ErrorStateView(error: _error!, onRetry: _fetchQueue)
              else if (_queueStatus == null)
                EmptyStateView(
                  icon: Icons.confirmation_number_outlined,
                  title: 'No Active Queue Right Now',
                  subtitle:
                      'Book a slot or check in to an upcoming confirmed booking to watch your live queue position.',
                  actionLabel: 'Browse Salons',
                  onAction: () => context.go('/explore'),
                )
              else ...[
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: AppColors.brandHeroGradient,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          StatusPill(
                            label: _queueStatus!.status.label,
                            color: bookingStatusColor(_queueStatus!.status),
                            pulse: true,
                          ),
                          const Spacer(),
                          const StatusPill(
                            label: 'AUTO-UPDATING (12s)',
                            color: AppColors.secondaryLight,
                            pulse: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      TweenAnimationBuilder<double>(
                        tween: Tween(
                          begin: 0.9,
                          end: 1.0,
                        ),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutBack,
                        builder: (context, scale, child) =>
                            Transform.scale(scale: scale, child: child),
                        child: Container(
                          width: 156,
                          height: 156,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.12),
                            border: Border.all(
                              color: AppColors.secondaryLight,
                              width: 3,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _queueStatus!.queuePosition != null
                                    ? 'QUEUE #'
                                    : 'STATUS',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _queueStatus!.queuePosition != null
                                  ? AnimatedNumberCounter(
                                      value: _queueStatus!.queuePosition!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 44,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    )
                                  : Icon(
                                      _queueStatus!.status ==
                                              BookingStatus.inProgress
                                          ? Icons.content_cut_rounded
                                          : Icons.event_available_rounded,
                                      color: AppColors.secondaryLight,
                                      size: 42,
                                    ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Ref: ${_queueStatus!.bookingReference}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _QueueMetricBox(
                              label: 'Ahead of You',
                              value: '${_queueStatus!.aheadCount}',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QueueMetricBox(
                              label: 'Est. Wait',
                              value: '${_queueStatus!.estimatedWaitMinutes} min',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (currentEta != null) ...[
                  AppFormSection(
                    title: 'Smart Distance & Departure ETA',
                    subtitle: currentEta.distanceKm != null
                        ? 'Live travel estimate + chair wait calculation'
                        : 'Enable GPS in Explore ("Near Me") to compute leave-now travel reminders',
                    icon: Icons.directions_walk_rounded,
                    children: [
                      if (currentEta.distanceKm != null) ...[
                        AppKeyValueRow(
                          label: 'Salon Distance',
                          value: '${currentEta.distanceKm!.toStringAsFixed(1)} km',
                        ),
                        AppKeyValueRow(
                          label: 'Est. Travel Time',
                          value: '${currentEta.travelMinutes} min',
                        ),
                      ],
                      AppKeyValueRow(
                        label: 'Barber Est. Ready At',
                        value: DateTimeUtils.displayTime(
                          currentEta.estimatedBarberReadyAt,
                        ),
                      ),
                      if (currentEta.suggestedLeaveAt != null)
                        AppKeyValueRow(
                          label: 'Suggested Departure',
                          value: currentEta.shouldLeaveNow
                              ? 'Leave Now'
                              : DateTimeUtils.displayTime(
                                  currentEta.suggestedLeaveAt,
                                ),
                          bold: true,
                          valueColor: currentEta.shouldLeaveNow
                              ? AppColors.warning
                              : AppColors.primary,
                        ),
                      AppKeyValueRow(
                        label: 'Escalating Leave Alerts',
                        value:
                            '$escalationCount / ${LocalNotificationService.maxLeaveEscalations} sent',
                      ),
                      if (_reminders.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        for (final r in _reminders.take(3))
                          AppKeyValueRow(
                            label: 'Scheduled Alert #${r.attemptNumber}',
                            value:
                                '${r.status}${r.scheduledFor != null ? ' • ${DateTimeUtils.displayTime(r.scheduledFor)}' : ''}',
                          ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (currentEta.distanceKm == null)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => ref
                                    .read(exploreProvider.notifier)
                                    .detectGpsLocation(),
                                icon: const Icon(Icons.my_location_rounded,
                                    size: 17),
                                label: const Text('Detect Location'),
                              ),
                            ),
                          if (currentEta.distanceKm == null)
                            const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => context.push('/settings'),
                              icon: const Icon(
                                  Icons.notifications_active_outlined,
                                  size: 17),
                              label: const Text('Alert Preferences'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cs.primaryContainer,
                      child: const Icon(Icons.content_cut_rounded),
                    ),
                    title: const Text('Stylist Live Status'),
                    subtitle: Text(_queueStatus!.barberLiveStatus.label),
                    trailing: StatusPill(
                      label: _queueStatus!.barberLiveStatus.label,
                      color: barberLiveStatusColor(
                        _queueStatus!.barberLiveStatus,
                      ),
                      pulse: _queueStatus!.barberLiveStatus ==
                          BarberLiveStatusValue.available,
                    ),
                  ),
                ),
                if (_activeSession != null) ...[
                  const SizedBox(height: 12),
                  AppFormSection(
                    title: 'Live Chair Session Progress',
                    subtitle: _activeSession!.currentStepNote ??
                        'Stylist live updates for your active service',
                    icon: Icons.content_cut_rounded,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                minHeight: 10,
                                value: (_activeSession!.progressPercentage
                                        .clamp(0, 100)) /
                                    100.0,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${_activeSession!.progressPercentage}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      StatusPill(
                        label: _activeSession!.status,
                        color: _activeSession!.isCompleted
                            ? AppColors.success
                            : AppColors.secondary,
                        pulse: _activeSession!.isActive,
                      ),
                    ],
                  ),
                ],
                if (_queueStatus!.status == BookingStatus.confirmed) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      try {
                        await ref
                            .read(myBookingsProvider.notifier)
                            .checkIn(_queueStatus!.bookingId);
                        await _fetchQueue();
                        if (context.mounted) {
                          AppSnackbar.showSuccess(
                            context,
                            'Checked in! You are now in the live chair queue.',
                          );
                        }
                      } catch (e) {
                        if (context.mounted) AppSnackbar.showError(context, e);
                      }
                    },
                    icon: const Icon(Icons.how_to_reg_rounded),
                    label: const Text('I Have Arrived — Check In Now'),
                  ),
                ],
                if (_queueStatus!.status == BookingStatus.confirmed ||
                    _queueStatus!.status == BookingStatus.checkedIn) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => context.push(
                      '/qr-scanner',
                      extra: activeBooking,
                    ),
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('Scan Barber Session QR'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _QueueMetricBox extends StatelessWidget {
  const _QueueMetricBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
