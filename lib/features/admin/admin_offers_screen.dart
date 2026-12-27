import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/admin_repository.dart';
import 'package:kurly_saloon/domain/models/wallet_offers_models.dart';
import 'package:kurly_saloon/features/admin/admin_shell.dart';

class AdminOffersScreen extends ConsumerStatefulWidget {
  const AdminOffersScreen({super.key});

  @override
  ConsumerState<AdminOffersScreen> createState() => _AdminOffersScreenState();
}

class _AdminOffersScreenState extends ConsumerState<AdminOffersScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<OfferModel> _offers = const [];
  bool _loading = true;
  Object? _error;
  String _statusFilter = 'ALL'; // ALL | ACTIVE | PAUSED

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref.read(adminRepositoryProvider).getGlobalOffers();
      if (!mounted) return;
      setState(() {
        _offers = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  List<OfferModel> get _filteredOffers {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _offers.where((o) {
      if (_statusFilter == 'ACTIVE' && !o.isActive) return false;
      if (_statusFilter == 'PAUSED' && o.isActive) return false;
      if (q.isEmpty) return true;
      return o.title.toLowerCase().contains(q) ||
          (o.couponCode ?? '').toLowerCase().contains(q) ||
          (o.description ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openOfferForm([OfferModel? existing]) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final codeCtrl = TextEditingController(text: existing?.couponCode ?? '');
    final valueCtrl = TextEditingController(
      text: (existing?.discountValue ??
              existing?.effectivePercentage ??
              existing?.effectiveFixed ??
              15)
          .toStringAsFixed(0),
    );
    final maxDiscCtrl = TextEditingController(
      text: existing?.maxDiscount?.toStringAsFixed(0) ?? '150',
    );
    final minAmountCtrl = TextEditingController(
      text: existing?.minBookingAmount?.toStringAsFixed(0) ?? '300',
    );
    final usageLimitCtrl = TextEditingController(
      text: existing?.usageLimit?.toString() ?? '500',
    );
    final perCustCtrl = TextEditingController(
      text: existing?.perCustomerUsageLimit?.toString() ?? '2',
    );

    var discountType =
        (existing?.discountType ?? '').toUpperCase() == 'FIXED_AMOUNT'
            ? 'FIXED_AMOUNT'
            : 'PERCENTAGE';
    var startDate = existing?.startDate ?? DateTime.now();
    var endDate =
        existing?.endDate ?? DateTime.now().add(const Duration(days: 90));
    var stackable = existing?.stackable ?? false;
    var active = existing?.isActive ?? true;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final inset = MediaQuery.viewInsetsOf(ctx).bottom;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 4, 20, inset + 24),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        existing == null
                            ? 'Create Global Offer'
                            : 'Edit Global Offer',
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      AppFormSection(
                        title: 'Global Campaign Identity',
                        icon: Icons.public_rounded,
                        children: [
                          TextFormField(
                            controller: titleCtrl,
                            validator: (v) =>
                                Validators.requiredText(v, 'Offer Name', min: 3),
                            decoration: const InputDecoration(
                              label:
                                  AppFormLabel('Offer Name', requiredField: true),
                              hintText: 'e.g. Kurly Welcome 15%',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: descCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Description',
                              hintText: 'Global 15% off up to Rs 150',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: codeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Coupon Code',
                              hintText: 'WELCOME15',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppFormSection(
                        title: 'Discount & Limits',
                        icon: Icons.percent_rounded,
                        children: [
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(
                                value: 'PERCENTAGE',
                                label: Text('Percentage %'),
                              ),
                              ButtonSegment(
                                value: 'FIXED_AMOUNT',
                                label: Text('Flat ₹ Off'),
                              ),
                            ],
                            selected: {discountType},
                            onSelectionChanged: (s) =>
                                setModalState(() => discountType = s.first),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: valueCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  validator: (v) => Validators.positiveNumber(
                                    v,
                                    discountType == 'PERCENTAGE'
                                        ? 'Discount %'
                                        : 'Discount ₹',
                                  ),
                                  decoration: InputDecoration(
                                    label: AppFormLabel(
                                      discountType == 'PERCENTAGE'
                                          ? 'Discount (%)'
                                          : 'Discount (₹)',
                                      requiredField: true,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: maxDiscCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Max Discount (₹)',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: minAmountCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Min Booking (₹)',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: usageLimitCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Total Usage Limit',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: perCustCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Per-Customer Limit',
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: ctx,
                                      initialDate: startDate,
                                      firstDate: DateTime(2024),
                                      lastDate: DateTime(2035),
                                    );
                                    if (picked != null) {
                                      setModalState(() => startDate = picked);
                                    }
                                  },
                                  icon:
                                      const Icon(Icons.today_rounded, size: 16),
                                  label: Text(
                                    'From ${DateTimeUtils.displayShortDate(startDate)}',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: ctx,
                                      initialDate: endDate,
                                      firstDate: startDate,
                                      lastDate: DateTime(2035),
                                    );
                                    if (picked != null) {
                                      setModalState(() => endDate = picked);
                                    }
                                  },
                                  icon:
                                      const Icon(Icons.event_rounded, size: 16),
                                  label: Text(
                                    'Till ${DateTimeUtils.displayShortDate(endDate)}',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Stackable with Wallet/Coins'),
                            value: stackable,
                            onChanged: (v) =>
                                setModalState(() => stackable = v),
                          ),
                          if (existing == null)
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Activate Immediately'),
                              value: active,
                              onChanged: (v) => setModalState(() => active = v),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed:
                                  saving ? null : () => Navigator.of(ctx).pop(),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      if (!formKey.currentState!.validate()) {
                                        return;
                                      }
                                      setModalState(() => saving = true);
                                      try {
                                        final repo = ref
                                            .read(adminRepositoryProvider);
                                        final val = double.parse(
                                            valueCtrl.text.trim());
                                        final maxDisc = double.tryParse(
                                            maxDiscCtrl.text.trim());
                                        final minBooking = double.tryParse(
                                            minAmountCtrl.text.trim());
                                        final usageLim = int.tryParse(
                                            usageLimitCtrl.text.trim());
                                        final perCust = int.tryParse(
                                            perCustCtrl.text.trim());

                                        if (existing == null) {
                                          await repo.createGlobalOffer(
                                            name: titleCtrl.text,
                                            description: descCtrl.text,
                                            couponCode: codeCtrl.text,
                                            discountType: discountType,
                                            discountValue: val,
                                            maxDiscount: maxDisc,
                                            minBookingAmount: minBooking,
                                            startDate: startDate,
                                            endDate: endDate,
                                            usageLimit: usageLim,
                                            perCustomerUsageLimit: perCust,
                                            stackable: stackable,
                                            active: active,
                                          );
                                        } else {
                                          await repo.updateGlobalOffer(
                                            existing.id,
                                            {
                                              'name': titleCtrl.text.trim(),
                                              'description':
                                                  descCtrl.text.trim(),
                                              'discountType': discountType,
                                              'discountValue': val,
                                              'maxDiscount': ?maxDisc,
                                              'minBookingAmount': ?minBooking,
                                              if (codeCtrl.text
                                                  .trim()
                                                  .isNotEmpty)
                                                'couponCode': codeCtrl.text
                                                    .trim()
                                                    .toUpperCase(),
                                              'startDate': DateTimeUtils
                                                  .formatLocalDateTime(
                                                      startDate),
                                              'endDate': DateTimeUtils
                                                  .formatLocalDateTime(endDate),
                                              'usageLimit': ?usageLim,
                                              'perCustomerUsageLimit': ?perCust,
                                              'stackable': stackable,
                                            },
                                          );
                                        }

                                        if (ctx.mounted) {
                                          Navigator.of(ctx).pop();
                                          AppSnackbar.showSuccess(
                                            ctx,
                                            existing == null
                                                ? 'Global offer created!'
                                                : 'Global offer updated!',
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
                              child: Text(saving
                                  ? 'Saving...'
                                  : (existing == null
                                      ? 'Create Offer'
                                      : 'Save Changes')),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    titleCtrl.dispose();
    descCtrl.dispose();
    codeCtrl.dispose();
    valueCtrl.dispose();
    maxDiscCtrl.dispose();
    minAmountCtrl.dispose();
    usageLimitCtrl.dispose();
    perCustCtrl.dispose();
  }

  Future<void> _showPerformance(OfferModel o) async {
    try {
      final perf = await ref
          .read(adminRepositoryProvider)
          .getGlobalOfferPerformance(o.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${o.title} — Performance'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppKeyValueRow(
                label: 'Total Redemptions',
                value: '${perf.totalRedemptions}',
                bold: true,
              ),
              AppKeyValueRow(
                label: 'Total Discount Given',
                value: CurrencyUtils.formatInr(perf.totalDiscountGiven),
              ),
              AppKeyValueRow(
                label: 'Revenue Generated',
                value: CurrencyUtils.formatInr(perf.totalRevenueGenerated),
                valueColor: AppColors.primary,
                bold: true,
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  Future<void> _showUsages(OfferModel o) async {
    try {
      final usages =
          await ref.read(adminRepositoryProvider).getGlobalOfferUsages(o.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${o.title} — Usages (${usages.length})'),
          content: SizedBox(
            width: 480,
            child: usages.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('No customer redemptions recorded yet.'),
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: usages.length,
                      separatorBuilder: (_, _) => const Divider(height: 12),
                      itemBuilder: (_, i) {
                        final u = usages[i];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: Text(
                            u.customerName ??
                                u.customerEmail ??
                                'Customer ${u.customerId ?? ''}',
                          ),
                          subtitle: Text(
                            [
                              if (u.bookingId != null) 'Booking ${u.bookingId}',
                              if (u.usedAt != null)
                                DateTimeUtils.displayDateTime(u.usedAt),
                            ].join(' • '),
                          ),
                          trailing: Text(
                            '-${CurrencyUtils.formatInr(u.discountAmount)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  Future<void> _deleteOffer(OfferModel o) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Archive Global Offer?'),
        content: Text('Delete/archive "${o.title}" from active offers?'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).deleteGlobalOffer(o.id);
      if (!mounted) return;
      AppSnackbar.showSuccess(context, 'Offer archived.');
      await _load();
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resp = Responsive.of(context);
    final cols = resp.gridColumns(minCardWidth: 340, maxColumns: 3);
    final filtered = _filteredOffers;
    final activeCount = _offers.where((o) => o.isActive).length;
    final totalRedemptions = _offers.fold<int>(0, (s, o) => s + o.usedCount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Global Offers Engine'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          ...buildAdminAppBarActions(context),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openOfferForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create Global Offer'),
      ),
      body: Column(
        children: [
          ResponsiveContainer(
            maxWidth: 1360,
            padding: EdgeInsets.fromLTRB(
              resp.horizontalPadding,
              12,
              resp.horizontalPadding,
              6,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusPill(
                      label: '${_offers.length} Global Offers',
                      color: AppColors.primary,
                      icon: Icons.public_rounded,
                    ),
                    StatusPill(
                      label: '$activeCount Active',
                      color: AppColors.success,
                    ),
                    StatusPill(
                      label: '$totalRedemptions Total Uses',
                      color: AppColors.info,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 220,
                        maxWidth: 420,
                      ),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Search offer title or coupon code...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                )
                              : null,
                        ),
                      ),
                    ),
                    for (final chip in const [
                      ('ALL', 'All'),
                      ('ACTIVE', 'Active'),
                      ('PAUSED', 'Paused'),
                    ])
                      ChoiceChip(
                        selected: _statusFilter == chip.$1,
                        label: Text(chip.$2),
                        onSelected: (_) =>
                            setState(() => _statusFilter = chip.$1),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: ShimmerListPlaceholder(count: 4, height: 120),
                  )
                : _error != null
                    ? ErrorStateView(error: _error!, onRetry: _load)
                    : filtered.isEmpty
                        ? EmptyStateView(
                            icon: Icons.campaign_outlined,
                            title: 'No Global Offers Found',
                            subtitle:
                                'Launch platform-wide percentage or flat discounts across eligible salons.',
                            actionLabel: 'Create Global Offer',
                            onAction: () => _openOfferForm(),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ResponsiveContainer(
                              maxWidth: 1360,
                              child: ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(0, 8, 0, 92),
                                itemCount: (filtered.length / cols).ceil(),
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, rowIdx) {
                                  final start = rowIdx * cols;
                                  final end =
                                      (start + cols).clamp(0, filtered.length);
                                  if (cols == 1) {
                                    return _buildOfferCard(filtered[start]);
                                  }
                                  return IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        for (int c = 0; c < cols; c++) ...[
                                          if (c > 0) const SizedBox(width: 12),
                                          if (start + c < end)
                                            Expanded(
                                              child: _buildOfferCard(
                                                  filtered[start + c]),
                                            )
                                          else
                                            const Expanded(
                                                child: SizedBox.shrink()),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfferCard(OfferModel o) {
    final pct = o.effectivePercentage;
    final fixed = o.effectiveFixed;
    final discLabel = pct != null
        ? '${pct.toStringAsFixed(0)}% OFF'
        : fixed != null
            ? '${CurrencyUtils.formatInr(fixed)} OFF'
            : 'SPECIAL OFFER';

    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (o.description != null && o.description!.isNotEmpty)
                      Text(
                        o.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              Switch(
                value: o.isActive,
                onChanged: (v) async {
                  try {
                    await ref
                        .read(adminRepositoryProvider)
                        .setGlobalOfferActive(o.id, v);
                    if (mounted) {
                      AppSnackbar.showSuccess(
                        context,
                        v ? 'Offer activated' : 'Offer deactivated',
                      );
                    }
                    await _load();
                  } catch (e) {
                    if (mounted) AppSnackbar.showError(context, e);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusPill(label: discLabel, color: AppColors.success),
              StatusPill(
                label: o.isActive ? 'ACTIVE' : 'PAUSED',
                color: o.isActive ? AppColors.primary : AppColors.warning,
              ),
              if (o.couponCode != null && o.couponCode!.isNotEmpty)
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.copy_rounded, size: 14),
                  label: Text(o.couponCode!),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: o.couponCode!));
                    AppSnackbar.showInfo(
                        context, 'Copied ${o.couponCode!}');
                  },
                ),
              StatusPill(
                label:
                    'Uses: ${o.usedCount}${o.usageLimit != null ? '/${o.usageLimit}' : ''}',
                color: AppColors.info,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            [
              if (o.minBookingAmount != null)
                'Min ${CurrencyUtils.formatInr(o.minBookingAmount)}',
              if (o.maxDiscount != null)
                'Cap ${CurrencyUtils.formatInr(o.maxDiscount)}',
              if (o.endDate != null)
                'Ends ${DateTimeUtils.displayShortDate(o.endDate)}',
            ].join(' • '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _openOfferForm(o),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit'),
              ),
              OutlinedButton.icon(
                onPressed: () => _showPerformance(o),
                icon: const Icon(Icons.insights_rounded, size: 16),
                label: const Text('Performance'),
              ),
              OutlinedButton.icon(
                onPressed: () => _showUsages(o),
                icon: const Icon(Icons.receipt_long_outlined, size: 16),
                label: const Text('Usages'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                onPressed: () => _deleteOffer(o),
                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text('Archive'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
