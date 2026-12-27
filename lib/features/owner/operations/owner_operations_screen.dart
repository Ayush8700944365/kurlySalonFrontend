import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/owner_catalog_barber_repository.dart';
import 'package:kurly_saloon/data/repositories/owner_operations_repository.dart';
import 'package:kurly_saloon/data/repositories/owner_salon_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/payment_review_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/domain/models/service_models.dart';

class OwnerOperationsScreen extends ConsumerStatefulWidget {
  const OwnerOperationsScreen({super.key});

  @override
  ConsumerState<OwnerOperationsScreen> createState() =>
      _OwnerOperationsScreenState();
}

class _OwnerOperationsScreenState extends ConsumerState<OwnerOperationsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<BranchModel> _branches = [];
  String? _branchId;

  List<BookingModel> _pending = [];
  List<BookingModel> _bookings = [];
  List<PaymentModel> _payments = [];
  BookingStatus? _statusFilter;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    Future.microtask(_loadInitial);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final branches =
          await ref.read(ownerSalonRepositoryProvider).getOwnerBranches();
      if (!mounted) return;
      _branches = branches;
      _branchId ??= branches.isNotEmpty ? branches.first.id : null;
      await _loadBranchOps();
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _loadBranchOps() async {
    if (_branchId == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ops = ref.read(ownerOperationsRepositoryProvider);
      final results = await Future.wait([
        ops.getPendingBookings(_branchId!),
        ops.getBranchBookingsPaged(_branchId!, status: _statusFilter),
        ops.getBranchPayments(_branchId!),
      ]);
      if (!mounted) return;
      setState(() {
        _pending = results[0] as List<BookingModel>;
        _bookings = (results[1] as dynamic).content as List<BookingModel>;
        _payments = results[2] as List<PaymentModel>;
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

  Future<void> _openWalkInDeskDialog() async {
    if (_branchId == null) return;
    final catalogRepo = ref.read(ownerCatalogBarberRepositoryProvider);
    List<PublicBranchServiceModel> offerings = [];
    List<BarberModel> barbers = [];
    try {
      final res = await Future.wait([
        catalogRepo.getBranchOfferings(_branchId!),
        catalogRepo.getBranchBarbers(_branchId!),
      ]);
      offerings = res[0] as List<PublicBranchServiceModel>;
      barbers = res[1] as List<BarberModel>;
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
      return;
    }

    if (!mounted) return;
    if (offerings.isEmpty || barbers.isEmpty) {
      AppSnackbar.showInfo(
        context,
        'Assign at least 1 service and 1 barber to this branch first.',
      );
      return;
    }

    // Auto-select an active/available stylist so front desk only fills 3 fields
    final preferredBarber = barbers.firstWhere(
      (b) => b.liveStatus == BarberLiveStatusValue.available,
      orElse: () => barbers.first,
    );
    var selectedOffering = offerings.first.offeringId;
    var selectedBarber = preferredBarber.barberProfileId;
    var autoCheckIn = true;
    var useEmail = false;
    final walkInFormKey = GlobalKey<FormState>();
    final emailCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final inset = MediaQuery.viewInsetsOf(ctx).bottom;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 4, 20, inset + 24),
            child: Form(
              key: walkInFormKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Quick Walk-In Desk',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Enter Name, Phone, and Service to queue a customer immediately.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  if (!useEmail) ...[
                    TextFormField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) {
                        if (useEmail) return null;
                        if (v == null || v.trim().length < 2) {
                          return 'Enter customer name';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'Customer Name *',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      validator: (v) {
                        if (useEmail) return null;
                        final clean = (v ?? '').trim();
                        if (!RegExp(r'^\d{10}$').hasMatch(clean)) {
                          return 'Enter 10-digit phone number';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'Customer Phone (10 digits) *',
                        counterText: '',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    TextFormField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Customer Email *',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  DropdownButtonFormField<String>(
                    initialValue: selectedOffering,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Service *',
                      prefixIcon: Icon(Icons.content_cut_rounded),
                    ),
                    items: offerings
                        .map(
                          (o) => DropdownMenuItem(
                            value: o.offeringId,
                            child: Text(
                              '${o.serviceName} (${CurrencyUtils.formatInr(o.price)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setModalState(() {
                      if (v != null) selectedOffering = v;
                    }),
                  ),
                  const SizedBox(height: 10),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      'Stylist (${barbers.firstWhere((b) => b.barberProfileId == selectedBarber, orElse: () => barbers.first).name}) & Options',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    children: [
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: selectedBarber,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Stylist'),
                        items: barbers
                            .map(
                              (b) => DropdownMenuItem(
                                value: b.barberProfileId,
                                child: Text(
                                  '${b.name} (${b.liveStatus.label})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setModalState(() {
                          if (v != null) selectedBarber = v;
                        }),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: false,
                            label: Text('Name + Phone'),
                          ),
                          ButtonSegment(
                            value: true,
                            label: Text('Registered Email'),
                          ),
                        ],
                        selected: {useEmail},
                        onSelectionChanged: (s) =>
                            setModalState(() => useEmail = s.first),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Auto Check-In to Live Queue'),
                        value: autoCheckIn,
                        onChanged: (v) => setModalState(() => autoCheckIn = v),
                      ),
                      TextField(
                        controller: notesCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Notes (optional)'),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () async {
                      if (!walkInFormKey.currentState!.validate()) return;
                      try {
                        await ref
                            .read(ownerOperationsRepositoryProvider)
                            .createWalkInBooking(
                              branchId: _branchId!,
                              barberProfileId: selectedBarber,
                              offeringId: selectedOffering,
                              customerEmail: useEmail ? emailCtrl.text : null,
                              customerName: useEmail ? null : nameCtrl.text,
                              customerPhone: useEmail ? null : phoneCtrl.text,
                              autoCheckIn: autoCheckIn,
                              notes: notesCtrl.text,
                            );
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                          AppSnackbar.showSuccess(ctx, 'Walk-In added to live queue!');
                        }
                        await _loadBranchOps();
                      } catch (e) {
                        if (ctx.mounted) AppSnackbar.showError(ctx, e);
                      }
                    },
                    icon: const Icon(Icons.bolt_rounded),
                    label: const Text('Add Walk-In to Queue'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    emailCtrl.dispose();
    nameCtrl.dispose();
    phoneCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _rejectBooking(BookingModel b) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Booking'),
        content: TextField(
          controller: reasonCtrl,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'Reason'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (ok != true || reason.isEmpty) return;

    try {
      await ref
          .read(ownerOperationsRepositoryProvider)
          .rejectBooking(_branchId!, b.id, reason);
      if (mounted) AppSnackbar.showSuccess(context, 'Booking rejected.');
      await _loadBranchOps();
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  Future<void> _collectPayment(BookingModel b) async {
    var method = PaymentMethod.cash;
    final refCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Collect Payment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Amount: ${CurrencyUtils.formatInr(b.servicePrice)}'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PaymentMethod.cash,
                  PaymentMethod.upi,
                  PaymentMethod.card,
                  PaymentMethod.online,
                ]
                    .map(
                      (m) => ChoiceChip(
                        selected: method == m,
                        label: Text(m.label),
                        onSelected: (_) => setDlgState(() => method = m),
                      ),
                    )
                    .toList(),
              ),
              if (method.isDigital) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: refCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reference / UTR (optional)',
                  ),
                ),
              ],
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
                  await ref
                      .read(ownerOperationsRepositoryProvider)
                      .collectPayment(
                        _branchId!,
                        b.id,
                        method: method,
                        providerReference: refCtrl.text,
                      );
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    AppSnackbar.showSuccess(ctx, 'Payment collected!');
                  }
                  await _loadBranchOps();
                } catch (e) {
                  if (ctx.mounted) AppSnackbar.showError(ctx, e);
                }
              },
              child: const Text('Collect'),
            ),
          ],
        ),
      ),
    );
    refCtrl.dispose();
  }

  Future<void> _runAction(Future<dynamic> Function() fn, String msg) async {
    try {
      await fn();
      if (mounted) AppSnackbar.showSuccess(context, msg);
      await _loadBranchOps();
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ops = ref.read(ownerOperationsRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Front Desk'),
        actions: [
          if (_branchId != null)
            IconButton(
              tooltip: 'Quick Walk-In',
              onPressed: _openWalkInDeskDialog,
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
          const NotificationBellButton(),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: 'Pending (${_pending.length})'),
            const Tab(text: 'Bookings'),
            const Tab(text: 'Payments'),
          ],
        ),
      ),
      floatingActionButton: _branchId == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _openWalkInDeskDialog,
              icon: const Icon(Icons.directions_walk_rounded),
              label: const Text('Walk-In'),
            ),
      body: _branches.isEmpty && !_loading
          ? EmptyStateView(
              icon: Icons.storefront_outlined,
              title: 'No Branches Found',
              subtitle:
                  'Create a Salon and Branch in the Salons tab to manage front-desk operations.',
              actionLabel: 'Refresh',
              onAction: _loadInitial,
            )
          : Column(
              children: [
                if (_branches.isNotEmpty)
                  ResponsiveContainer(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: DropdownButtonFormField<String>(
                      initialValue: _branchId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Active Branch',
                        prefixIcon: Icon(Icons.store_mall_directory_outlined),
                      ),
                      items: _branches
                          .map(
                            (b) => DropdownMenuItem(
                              value: b.id,
                              child: Text(
                                b.branchName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _branchId = v);
                          _loadBranchOps();
                        }
                      },
                    ),
                  ),
                Expanded(
                  child: _loading
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: ShimmerListPlaceholder(count: 4, height: 120),
                        )
                      : _error != null
                          ? ErrorStateView(
                              error: _error!,
                              onRetry: _loadBranchOps,
                            )
                          : TabBarView(
                              controller: _tabs,
                              children: [
                                _buildPendingTab(ops),
                                _buildBookingsTab(ops),
                                _buildPaymentsTab(ops),
                              ],
                            ),
                ),
              ],
            ),
    );
  }

  Widget _buildPendingTab(OwnerOperationsRepository ops) {
    if (_pending.isEmpty) {
      return const EmptyStateView(
        icon: Icons.mark_chat_read_outlined,
        title: 'No Pending Approvals',
        subtitle: 'New customer pre-bookings awaiting approval appear here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _loadBranchOps,
      child: ResponsiveContainer(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 90),
          itemCount: _pending.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final b = _pending[i];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            b.serviceName ?? 'Service',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        StatusPill(
                          label: b.status.label,
                          color: bookingStatusColor(b.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${b.customerName ?? b.customerEmail ?? 'Customer'} • Stylist: ${b.barberName ?? '-'}',
                    ),
                    Text(DateTimeUtils.displayDateTime(b.scheduledStartAt)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _rejectBooking(b),
                            child: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => _runAction(
                              () => ops.approveBooking(_branchId!, b.id),
                              'Booking approved!',
                            ),
                            child: const Text('Approve'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBookingsTab(OwnerOperationsRepository ops) {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              FilterChip(
                selected: _statusFilter == null,
                label: const Text('All'),
                onSelected: (_) {
                  setState(() => _statusFilter = null);
                  _loadBranchOps();
                },
              ),
              const SizedBox(width: 8),
              ...BookingStatus.values.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: _statusFilter == s,
                    label: Text(s.label),
                    onSelected: (_) {
                      setState(() => _statusFilter = s);
                      _loadBranchOps();
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _bookings.isEmpty
              ? const EmptyStateView(
                  icon: Icons.event_note_outlined,
                  title: 'No Bookings',
                  subtitle: 'No bookings match the selected status.',
                )
              : RefreshIndicator(
                  onRefresh: _loadBranchOps,
                  child: ResponsiveContainer(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(0, 8, 0, 90),
                      itemCount: _bookings.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final b = _bookings[i];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(15),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${b.serviceName ?? 'Service'} (${b.bookingReference})',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    StatusPill(
                                      label: b.status.label,
                                      color: bookingStatusColor(b.status),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Customer: ${b.customerName ?? '-'} • Barber: ${b.barberName ?? '-'}',
                                ),
                                Text(
                                  '${DateTimeUtils.displayDateTime(b.scheduledStartAt)} • ${CurrencyUtils.formatInr(b.servicePrice)}',
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (b.status == BookingStatus.checkedIn)
                                      FilledButton(
                                        onPressed: () => _runAction(
                                          () => ops.startBooking(
                                              _branchId!, b.id),
                                          'Service started',
                                        ),
                                        child: const Text('Start'),
                                      ),
                                    if (b.status == BookingStatus.inProgress)
                                      FilledButton(
                                        onPressed: () => _runAction(
                                          () => ops.completeBooking(
                                              _branchId!, b.id),
                                          'Service completed',
                                        ),
                                        child: const Text('Complete'),
                                      ),
                                    if (b.status == BookingStatus.confirmed)
                                      OutlinedButton(
                                        onPressed: () => _runAction(
                                          () => ops.noShowBooking(
                                              _branchId!, b.id),
                                          'Marked No-Show',
                                        ),
                                        child: const Text('No-Show'),
                                      ),
                                    if (b.status != BookingStatus.cancelled &&
                                        b.status != BookingStatus.rejected)
                                      OutlinedButton.icon(
                                        onPressed: () => _collectPayment(b),
                                        icon: const Icon(
                                          Icons.payments_outlined,
                                          size: 16,
                                        ),
                                        label: const Text('Collect Pay'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildPaymentsTab(OwnerOperationsRepository ops) {
    if (_payments.isEmpty) {
      return const EmptyStateView(
        icon: Icons.payments_outlined,
        title: 'No Payments Yet',
        subtitle: 'Branch payment receipts will show up here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _loadBranchOps,
      child: ResponsiveContainer(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 90),
          itemCount: _payments.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final p = _payments[i];
            return Card(
              child: ListTile(
                title: Text(
                  '${CurrencyUtils.formatInr(p.amount)} • ${p.paymentMethod.label}',
                ),
                subtitle: Text(
                  'Booking: ${p.bookingReference ?? p.bookingId}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StatusPill(
                      label: p.status.label,
                      color: paymentStatusColor(p.status),
                    ),
                    if (p.status == PaymentStatus.paid) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => _runAction(
                          () => ops.refundPayment(_branchId!, p.bookingId),
                          'Payment refunded',
                        ),
                        child: const Text('Refund'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
