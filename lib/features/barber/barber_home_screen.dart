import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/core/widgets/qr_session_helper.dart';
import 'package:kurly_saloon/core/widgets/salon_avatar_image.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/barber_repository.dart';
import 'package:kurly_saloon/data/repositories/service_session_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/service_session_models.dart';
import 'package:qr_flutter/qr_flutter.dart';

class BarberHomeScreen extends ConsumerStatefulWidget {
  const BarberHomeScreen({super.key});

  @override
  ConsumerState<BarberHomeScreen> createState() => _BarberHomeScreenState();
}

class _BarberHomeScreenState extends ConsumerState<BarberHomeScreen> {
  BarberModel? _me;
  List<String> _branchIds = [];
  List<BarberAvailabilityModel> _availabilities = [];
  String? _selectedBranchId;
  BarberLiveStatusValue _liveStatus = BarberLiveStatusValue.offDuty;
  List<BookingModel> _activeBookings = [];
  List<ServiceSessionModel> _activeSessions = [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(barberRepositoryProvider);
      final me = await repo.getMyProfile();
      final avail = await repo.getMyAvailability(me.barberProfileId);
      final bookingsPaged = await repo.getMyBookingsPaged(page: 0, size: 50);
      List<ServiceSessionModel> sessions = [];
      try {
        sessions = await ref
            .read(serviceSessionRepositoryProvider)
            .barberGetActiveSessions();
      } catch (_) {}

      final branchSet = <String>{
        ...avail.map((a) => a.branchId).where((id) => id.isNotEmpty),
        ...bookingsPaged.content
            .map((b) => b.branchId)
            .where((id) => id.isNotEmpty),
      };
      if (me.branchId != null && me.branchId!.isNotEmpty) {
        branchSet.add(me.branchId!);
      }

      if (!mounted) return;
      setState(() {
        _me = me;
        _availabilities = avail;
        _liveStatus = me.liveStatus;
        _branchIds = branchSet.toList();
        _selectedBranchId ??=
            _branchIds.isNotEmpty ? _branchIds.first : null;
        _activeBookings =
            bookingsPaged.content.where((b) => b.status.isActive).toList();
        _activeSessions = sessions;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _checkIn() async {
    if (_selectedBranchId == null) return;
    try {
      final res =
          await ref.read(barberRepositoryProvider).checkIn(_selectedBranchId!);
      setState(() => _liveStatus = res.status);
      if (mounted) {
        AppSnackbar.showSuccess(
          context,
          'Checked in! Status is ${res.status.label}.',
        );
      }
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  Future<void> _updateStatus(BarberLiveStatusValue status) async {
    if (_selectedBranchId == null) return;
    try {
      final res = await ref
          .read(barberRepositoryProvider)
          .updateLiveStatus(_selectedBranchId!, status);
      setState(() => _liveStatus = res.status);
      if (mounted) {
        AppSnackbar.showSuccess(context, 'Status updated: ${res.status.label}');
      }
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  Future<void> _checkOut() async {
    if (_selectedBranchId == null) return;
    try {
      final res = await ref
          .read(barberRepositoryProvider)
          .checkOut(_selectedBranchId!);
      setState(() => _liveStatus = res.status);
      if (mounted) AppSnackbar.showSuccess(context, 'Checked out of shift.');
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  Future<void> _showSessionQrDialog(BookingModel booking) async {
    if (_me == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _DynamicSessionQrDialog(
        booking: booking,
        barberProfileId: _me!.barberProfileId,
      ),
    );
    await _load();
  }

  Future<void> _openProgressSheet(
    BookingModel booking,
    ServiceSessionModel? existingSession,
  ) async {
    var progress = (existingSession?.progressPercentage ?? 25).toDouble();
    final noteCtrl = TextEditingController(
      text: existingSession?.currentStepNote ?? '',
    );
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final inset = MediaQuery.viewInsetsOf(ctx).bottom;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 8, 20, inset + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Live Chair Progress (${progress.round()}%)',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  '${booking.customerName ?? 'Customer'} • ${booking.serviceName ?? 'Service'}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Slider(
                  value: progress.clamp(0, 100),
                  min: 0,
                  max: 100,
                  divisions: 10,
                  label: '${progress.round()}%',
                  onChanged: (v) => setModalState(() => progress = v),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ('Wash 25%', 25.0),
                    ('Cut 50%', 50.0),
                    ('Styling 80%', 80.0),
                    ('Finishing 100%', 100.0),
                  ].map((preset) {
                    return ActionChip(
                      label: Text(preset.$1),
                      onPressed: () => setModalState(() {
                        progress = preset.$2;
                        noteCtrl.text = preset.$1;
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Current Step Note',
                    hintText: 'e.g. Fade blending almost complete',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: saving
                            ? null
                            : () async {
                                setModalState(() => saving = true);
                                try {
                                  final sessionRepo = ref.read(
                                    serviceSessionRepositoryProvider,
                                  );
                                  var sid = existingSession?.sessionId ?? '';
                                  if (sid.isEmpty) {
                                    final gen = await sessionRepo
                                        .barberGenerateQr(booking.id);
                                    sid = gen.sessionId;
                                  }
                                  await sessionRepo.barberUpdateProgress(
                                    sessionId: sid,
                                    progressPercentage: progress.round(),
                                    currentStepNote: noteCtrl.text,
                                  );
                                  if (progress.round() >= 100) {
                                    await sessionRepo.barberCompleteSession(sid);
                                  }
                                  if (ctx.mounted) {
                                    Navigator.of(ctx).pop();
                                    AppSnackbar.showSuccess(
                                      ctx,
                                      'Updated chair progress to ${progress.round()}%!',
                                    );
                                  }
                                  await _load();
                                } catch (e) {
                                  if (ctx.mounted) {
                                    setModalState(() => saving = false);
                                    AppSnackbar.showError(ctx, e);
                                  }
                                }
                              },
                        child: Text(saving ? 'Updating...' : 'Save Progress'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    noteCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(barberRepositoryProvider);
    final isTempUnavail =
        _liveStatus == BarberLiveStatusValue.temporarilyUnavailable;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Barber Shift & Queue'),
        actions: const [NotificationBellButton()],
      ),
      body: _loading && _me == null
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: ShimmerListPlaceholder(count: 4, height: 130),
            )
          : _error != null && _me == null
              ? ErrorStateView(error: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ResponsiveContainer(
                    maxWidth: 760,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      children: [
                        if (_me != null)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  SalonAvatarImage(
                                    name: _me!.name,
                                    imageUrl: _me!.profileImageUrl,
                                    size: 56,
                                    isCircle: true,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _me!.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge,
                                        ),
                                        Text(
                                          '${_me!.experienceYears} yrs • ${_me!.specializations.join(', ')}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusPill(
                                    label: _liveStatus.label,
                                    color: barberLiveStatusColor(_liveStatus),
                                    pulse: _liveStatus ==
                                            BarberLiveStatusValue.available ||
                                        _liveStatus ==
                                            BarberLiveStatusValue.onDuty,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Shift Control',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 10),
                                if (_branchIds.isNotEmpty)
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedBranchId,
                                    decoration: const InputDecoration(
                                      labelText: 'Assigned Branch ID',
                                    ),
                                    items: _branchIds
                                        .map(
                                          (id) => DropdownMenuItem(
                                            value: id,
                                            child: Text('Branch: $id'),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) =>
                                        setState(() => _selectedBranchId = v),
                                  )
                                else
                                  const Text(
                                    'No branch assignments detected yet. Ask your Salon Owner to assign you to a branch.',
                                  ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: _selectedBranchId == null
                                            ? null
                                            : _checkIn,
                                        icon: const Icon(Icons.login_rounded,
                                            size: 18),
                                        label: const Text('Check In'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _selectedBranchId == null
                                            ? null
                                            : _checkOut,
                                        icon: const Icon(Icons.logout_rounded,
                                            size: 18),
                                        label: const Text('Check Out'),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Update Live Availability',
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    BarberLiveStatusValue.available,
                                    BarberLiveStatusValue.onBreak,
                                    BarberLiveStatusValue.temporarilyUnavailable,
                                  ].map((s) {
                                    // Audit Finding #3: From TEMPORARILY_UNAVAILABLE,
                                    // only returning directly to AVAILABLE is allowed.
                                    final enabled = _selectedBranchId != null &&
                                        (!isTempUnavail ||
                                            s ==
                                                BarberLiveStatusValue
                                                    .available);
                                    return ChoiceChip(
                                      selected: _liveStatus == s,
                                      label: Text(s.label),
                                      onSelected: enabled
                                          ? (_) => _updateStatus(s)
                                          : null,
                                    );
                                  }).toList(),
                                ),
                                if (isTempUnavail)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      'Currently Temporarily Unavailable — switch back to Available before taking breaks.',
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (_availabilities.isNotEmpty) ...[
                          AppFormSection(
                            title: 'My Shift Availability',
                            subtitle:
                                'Weekly schedules synced across assigned branches',
                            icon: Icons.calendar_view_week_rounded,
                            children: _availabilities
                                .expand((a) => a.daySchedules.map(
                                      (d) => AppKeyValueRow(
                                        label: d.dayOfWeek,
                                        value:
                                            '${DateTimeUtils.formatTimeString(d.openingTime)} - ${DateTimeUtils.formatTimeString(d.closingTime)}',
                                      ),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 16),
                        ],
                        Text(
                          'Active Chair Queue (${_activeBookings.length})',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 10),
                        if (_activeBookings.isEmpty)
                          const EmptyStateView(
                            icon: Icons.event_available_outlined,
                            title: 'Queue Clear',
                            subtitle:
                                'Checked-in and upcoming customer bookings assigned to you appear here.',
                          )
                        else
                          ..._activeBookings.map(
                            (b) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(15),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              b.serviceName ?? 'Service',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium,
                                            ),
                                          ),
                                          StatusPill(
                                            label: b.status.label,
                                            color: bookingStatusColor(b.status),
                                            pulse: b.status ==
                                                BookingStatus.inProgress,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Customer: ${b.customerName ?? 'Guest'} • ${CurrencyUtils.formatInr(b.servicePrice)}',
                                      ),
                                      Text(
                                        '${DateTimeUtils.displayDateTime(b.scheduledStartAt)}${b.queuePosition != null ? ' • Queue #${b.queuePosition}' : ''}',
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          if (b.status ==
                                              BookingStatus.checkedIn)
                                            FilledButton(
                                              onPressed: () async {
                                                try {
                                                  await repo.startBooking(b.id);
                                                  await _load();
                                                  if (context.mounted) {
                                                    AppSnackbar.showSuccess(
                                                      context,
                                                      'Started! Live status set to Busy.',
                                                    );
                                                  }
                                                } catch (e) {
                                                  if (context.mounted) {
                                                    AppSnackbar.showError(
                                                        context, e);
                                                  }
                                                }
                                              },
                                              child: const Text('Start Service'),
                                            ),
                                          if (b.status ==
                                              BookingStatus.inProgress) ...[
                                            Builder(
                                              builder: (_) {
                                                ServiceSessionModel? match;
                                                for (final s in _activeSessions) {
                                                  if (s.bookingId == b.id) {
                                                    match = s;
                                                    break;
                                                  }
                                                }
                                                return OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _openProgressSheet(
                                                    b,
                                                    match,
                                                  ),
                                                  icon: const Icon(
                                                    Icons.tune_rounded,
                                                    size: 18,
                                                  ),
                                                  label: Text(
                                                    match != null
                                                        ? 'Progress (${match.progressPercentage}%)'
                                                        : 'Update Progress',
                                                  ),
                                                );
                                              },
                                            ),
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    AppColors.success,
                                              ),
                                              onPressed: () async {
                                                try {
                                                  await repo
                                                      .completeBooking(b.id);
                                                  await _load();
                                                  if (context.mounted) {
                                                    AppSnackbar.showSuccess(
                                                      context,
                                                      'Completed! Status set to Available.',
                                                    );
                                                  }
                                                } catch (e) {
                                                  if (context.mounted) {
                                                    AppSnackbar.showError(
                                                        context, e);
                                                  }
                                                }
                                              },
                                              child: const Text(
                                                  'Complete Service'),
                                            ),
                                          ],
                                          if (b.status ==
                                              BookingStatus.confirmed)
                                            OutlinedButton(
                                              onPressed: () async {
                                                try {
                                                  await repo
                                                      .noShowBooking(b.id);
                                                  await _load();
                                                  if (context.mounted) {
                                                    AppSnackbar.showInfo(
                                                      context,
                                                      'Marked as No-Show.',
                                                    );
                                                  }
                                                } catch (e) {
                                                  if (context.mounted) {
                                                    AppSnackbar.showError(
                                                        context, e);
                                                  }
                                                }
                                              },
                                              child: const Text('Mark No-Show'),
                                            ),
                                          if (b.status ==
                                                  BookingStatus.confirmed ||
                                              b.status ==
                                                  BookingStatus.checkedIn ||
                                              b.status ==
                                                  BookingStatus.inProgress)
                                            OutlinedButton.icon(
                                              onPressed: () =>
                                                  _showSessionQrDialog(b),
                                              icon: const Icon(
                                                Icons.qr_code_2_rounded,
                                                size: 18,
                                              ),
                                              label: const Text('Session QR'),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
    );
  }
}

class _DynamicSessionQrDialog extends ConsumerStatefulWidget {
  const _DynamicSessionQrDialog({
    required this.booking,
    required this.barberProfileId,
  });

  final BookingModel booking;
  final String barberProfileId;

  @override
  ConsumerState<_DynamicSessionQrDialog> createState() =>
      _DynamicSessionQrDialogState();
}

class _DynamicSessionQrDialogState
    extends ConsumerState<_DynamicSessionQrDialog> {
  ServiceSessionModel? _serverSession;
  QrSessionPayload? _fallbackPayload;
  late Timer _ticker;
  bool _loading = true;
  bool _usingFallback = false;
  int _secondsLeft = 300;

  @override
  void initState() {
    super.initState();
    _initSessionQr();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final exp = _serverSession?.qrExpiresAt;
      if (exp != null) {
        final left = exp.difference(DateTime.now()).inSeconds;
        setState(() => _secondsLeft = left < 0 ? 0 : left);
      } else if (_fallbackPayload != null) {
        setState(() => _secondsLeft = _fallbackPayload!.secondsRemaining);
      }
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Future<void> _initSessionQr() async {
    setState(() => _loading = true);
    try {
      final session = await ref
          .read(serviceSessionRepositoryProvider)
          .barberGenerateQr(widget.booking.id);
      if (!mounted) return;
      final exp = session.qrExpiresAt;
      setState(() {
        _serverSession = session;
        _fallbackPayload = null;
        _usingFallback = false;
        _secondsLeft = exp != null
            ? exp.difference(DateTime.now()).inSeconds.clamp(0, 3600)
            : 300;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      _generateLocalFallback();
    }
  }

  Future<void> _regenerateQr() async {
    final existingId = _serverSession?.sessionId ?? '';
    if (existingId.isNotEmpty && !_usingFallback) {
      setState(() => _loading = true);
      try {
        final regenerated = await ref
            .read(serviceSessionRepositoryProvider)
            .barberRegenerateQr(existingId);
        if (!mounted) return;
        final exp = regenerated.qrExpiresAt;
        setState(() {
          _serverSession = regenerated;
          _secondsLeft = exp != null
              ? exp.difference(DateTime.now()).inSeconds.clamp(0, 3600)
              : 300;
          _loading = false;
        });
        return;
      } catch (_) {}
    }
    _generateLocalFallback();
  }

  void _generateLocalFallback() {
    final payload = QrSessionPayload.createDynamic(
      bookingId: widget.booking.id,
      bookingReference: widget.booking.bookingReference,
      branchId: widget.booking.branchId,
      barberProfileId: widget.barberProfileId,
      salonId: widget.booking.salonId,
    );
    setState(() {
      _fallbackPayload = payload;
      _serverSession = null;
      _usingFallback = true;
      _secondsLeft = payload.secondsRemaining;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final expired = _secondsLeft <= 0;
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');
    final encoded = (_serverSession?.qrToken?.isNotEmpty ?? false)
        ? _serverSession!.qrToken!
        : (_fallbackPayload?.encode() ?? widget.booking.bookingReference);

    return AlertDialog(
      title: Text(
        _usingFallback ? 'Dynamic Session QR (Offline Fallback)' : 'Server Session QR',
      ),
      content: _loading
          ? const SizedBox(
              height: 220,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Have ${widget.booking.customerName ?? 'your customer'} scan this single-use QR to activate the session.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: expired ? AppColors.error : AppColors.primary,
                      ),
                    ),
                    child: QrImageView(
                      data: encoded,
                      size: 190,
                    ),
                  ),
                  const SizedBox(height: 10),
                  StatusPill(
                    label: expired
                        ? 'EXPIRED — REGENERATE'
                        : 'Expires in $mins:$secs',
                    color: expired ? AppColors.error : AppColors.success,
                    icon: Icons.timer_outlined,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Booking: ${widget.booking.bookingReference}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
      actions: [
        TextButton.icon(
          onPressed: _loading
              ? null
              : () {
                  Clipboard.setData(ClipboardData(text: encoded));
                  AppSnackbar.showSuccess(context, 'QR token copied');
                },
          icon: const Icon(Icons.copy_rounded, size: 16),
          label: const Text('Copy Token'),
        ),
        TextButton.icon(
          onPressed: _loading ? null : _regenerateQr,
          icon: const Icon(Icons.refresh_rounded, size: 16),
          label: const Text('Regenerate'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
