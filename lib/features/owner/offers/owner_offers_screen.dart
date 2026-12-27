import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/owner_salon_repository.dart';
import 'package:kurly_saloon/data/repositories/wallet_offers_repository.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/domain/models/wallet_offers_models.dart';

class OwnerOffersScreen extends ConsumerStatefulWidget {
  const OwnerOffersScreen({super.key});

  @override
  ConsumerState<OwnerOffersScreen> createState() => _OwnerOffersScreenState();
}

class _OwnerOffersScreenState extends ConsumerState<OwnerOffersScreen> {
  List<SalonModel> _salons = const [];
  List<BranchModel> _branches = const [];
  String? _salonId;
  List<OfferModel> _offers = const [];
  bool _loading = true;
  bool _backendMissing = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadInitial);
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
      _backendMissing = false;
    });
    try {
      final salons = await ref.read(ownerSalonRepositoryProvider).getMySalons();
      if (!mounted) return;
      _salons = salons;
      _salonId ??= salons.isNotEmpty ? salons.first.id : null;
      await _loadSalonOffers();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e;
      });
    }
  }

  Future<void> _loadSalonOffers() async {
    if (_salonId == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _backendMissing = false;
    });
    try {
      final branches = await ref
          .read(ownerSalonRepositoryProvider)
          .getBranchesBySalon(_salonId!);
      final offers =
          await ref.read(walletOffersRepositoryProvider).getOwnerOffers(_salonId!);
      if (!mounted) return;
      setState(() {
        _branches = branches;
        _backendMissing = offers == null;
        _offers = offers ?? const [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e;
      });
    }
  }

  Future<void> _openCreateOfferSheet() async {
    if (_salonId == null) return;
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final discountCtrl = TextEditingController(text: '15');
    final maxDiscCtrl = TextEditingController(text: '200');
    final minSpendCtrl = TextEditingController(text: '399');
    final usageLimitCtrl = TextEditingController(text: '100');
    final perCustomerCtrl = TextEditingController(text: '1');

    var discountMode = 'PERCENTAGE';
    var scope = 'SALON_OFFERS';
    var stackable = false;
    var startDate = DateTime.now();
    var endDate = DateTime.now().add(const Duration(days: 30));
    final selectedBranches = <String>{};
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
            padding: EdgeInsets.fromLTRB(20, 4, 20, inset + 24),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Create Promotional Offer',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  AppFormSection(
                    title: 'Offer Details',
                    icon: Icons.local_offer_outlined,
                    children: [
                      TextFormField(
                        controller: titleCtrl,
                        validator: (v) =>
                            Validators.requiredText(v, 'Offer Name', min: 3),
                        decoration: const InputDecoration(
                          label: AppFormLabel('Offer Name', requiredField: true),
                          hintText: 'e.g. Festive Style 15% Off',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText: 'Terms or highlights shown to customers',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Coupon Code (optional)',
                          hintText: 'FESTIVE15',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppFormSection(
                    title: 'Discount & Eligibility Rules',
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
                        selected: {discountMode},
                        onSelectionChanged: (s) =>
                            setModalState(() => discountMode = s.first),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: discountCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              validator: (v) => Validators.positiveNumber(
                                v,
                                discountMode == 'PERCENTAGE'
                                    ? 'Discount %'
                                    : 'Discount ₹',
                              ),
                              decoration: InputDecoration(
                                label: AppFormLabel(
                                  discountMode == 'PERCENTAGE'
                                      ? 'Discount (%)'
                                      : 'Fixed Discount (₹)',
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
                              controller: minSpendCtrl,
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
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: perCustomerCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Per-Customer Limit',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: scope,
                              isExpanded: true,
                              decoration:
                                  const InputDecoration(labelText: 'Offer Scope'),
                              items: const [
                                DropdownMenuItem(
                                  value: 'SALON_OFFERS',
                                  child: Text('Salon-Specific Offer'),
                                ),
                                DropdownMenuItem(
                                  value: 'GLOBAL_OFFERS',
                                  child: Text('Global KurlySaloon Offer'),
                                ),
                                DropdownMenuItem(
                                  value: 'NEW_CUSTOMER_OFFERS',
                                  child: Text('New Customer Offer'),
                                ),
                                DropdownMenuItem(
                                  value: 'WALLET_OFFERS',
                                  child: Text('Wallet Offer'),
                                ),
                                DropdownMenuItem(
                                  value: 'COIN_REDEMPTION_OFFERS',
                                  child: Text('Coin Redemption Offer'),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setModalState(() => scope = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Allow Stacking with Wallet/Coins'),
                        value: stackable,
                        onChanged: (v) => setModalState(() => stackable = v),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final d = await showDatePicker(
                                  context: ctx,
                                  initialDate: startDate,
                                  firstDate: DateTime(2024),
                                  lastDate: DateTime(2032),
                                );
                                if (d != null) {
                                  setModalState(() => startDate = d);
                                }
                              },
                              icon: const Icon(Icons.today_rounded, size: 16),
                              label: Text(
                                'From ${DateTimeUtils.displayShortDate(startDate)}',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final d = await showDatePicker(
                                  context: ctx,
                                  initialDate: endDate,
                                  firstDate: startDate,
                                  lastDate: DateTime(2032),
                                );
                                if (d != null) {
                                  setModalState(() => endDate = d);
                                }
                              },
                              icon: const Icon(Icons.event_rounded, size: 16),
                              label: Text(
                                'Till ${DateTimeUtils.displayShortDate(endDate)}',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (_branches.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    AppFormSection(
                      title: 'Applicable Branches',
                      subtitle: 'Leave empty to apply salon-wide',
                      icon: Icons.storefront_outlined,
                      children: [
                        Text(
                          'Branches',
                          style: Theme.of(ctx).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _branches.map((b) {
                            final sel = selectedBranches.contains(b.id);
                            return FilterChip(
                              selected: sel,
                              label: Text(b.branchName),
                              onSelected: (v) => setModalState(() {
                                if (v) {
                                  selectedBranches.add(b.id);
                                } else {
                                  selectedBranches.remove(b.id);
                                }
                              }),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ],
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
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() => saving = true);
                                  try {
                                    final amount =
                                        double.parse(discountCtrl.text.trim());
                                    await ref
                                        .read(walletOffersRepositoryProvider)
                                        .createOwnerOffer(
                                          salonId: _salonId!,
                                          title: titleCtrl.text,
                                          description: descCtrl.text,
                                          couponCode: codeCtrl.text,
                                          discountType: discountMode,
                                          discountValue: amount,
                                          maxDiscount: double.tryParse(
                                            maxDiscCtrl.text.trim(),
                                          ),
                                          minBookingAmount: double.tryParse(
                                            minSpendCtrl.text.trim(),
                                          ),
                                          startDate: startDate,
                                          endDate: endDate,
                                          usageLimit: int.tryParse(
                                            usageLimitCtrl.text.trim(),
                                          ),
                                          perCustomerUsageLimit: int.tryParse(
                                            perCustomerCtrl.text.trim(),
                                          ),
                                          scope: scope,
                                          applicableBranchIds:
                                              selectedBranches.toList(),
                                          stackable: stackable,
                                        );
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop();
                                      AppSnackbar.showSuccess(
                                        ctx,
                                        'Offer created successfully!',
                                      );
                                    }
                                    await _loadSalonOffers();
                                  } catch (e) {
                                    if (ctx.mounted) {
                                      setModalState(() => saving = false);
                                      if (e is ApiException && e.isNotFound) {
                                        AppSnackbar.showError(
                                          ctx,
                                          'Backend endpoint /api/offers/owner is not yet implemented.',
                                        );
                                      } else {
                                        AppSnackbar.showError(ctx, e);
                                      }
                                    }
                                  }
                                },
                          child: Text(saving ? 'Saving...' : 'Create Offer'),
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
    );
    titleCtrl.dispose();
    descCtrl.dispose();
    codeCtrl.dispose();
    discountCtrl.dispose();
    maxDiscCtrl.dispose();
    minSpendCtrl.dispose();
    usageLimitCtrl.dispose();
    perCustomerCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Partner Offers & Coupons'),
        actions: [
          IconButton(
            onPressed: _loadSalonOffers,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: _salonId == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _openCreateOfferSheet,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create Offer'),
            ),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 820,
          child: Column(
            children: [
              if (_salons.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 6),
                  child: DropdownButtonFormField<String>(
                    initialValue: _salonId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Select Salon'),
                    items: _salons
                        .map(
                          (s) => DropdownMenuItem<String>(
                            value: s.id,
                            child: Text(
                              s.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _salonId = v);
                        _loadSalonOffers();
                      }
                    },
                  ),
                ),
              Expanded(
                child: _loading
                    ? const AppLoadingView(message: 'Loading salon offers...')
                    : _error != null
                        ? ErrorStateView(
                            error: _error!,
                            onRetry: _loadSalonOffers,
                          )
                        : _backendMissing
                            ? EmptyStateView(
                                icon: Icons.local_offer_outlined,
                                title: 'Offers Endpoint Pending on Backend',
                                subtitle:
                                    'Connected to /api/owner/salons/$_salonId/offers (404 from current Spring Boot server). You can preview the Create Offer form using the button below.',
                                actionLabel: 'Retry Check',
                                onAction: _loadSalonOffers,
                              )
                            : _offers.isEmpty
                                ? EmptyStateView(
                                    icon: Icons.campaign_outlined,
                                    title: 'No Salon Offers Created',
                                    subtitle:
                                        'Create percentage or flat discounts for your customers.',
                                    actionLabel: 'Create Offer',
                                    onAction: _openCreateOfferSheet,
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                      0,
                                      8,
                                      0,
                                      90,
                                    ),
                                    itemCount: _offers.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (_, i) {
                                      final o = _offers[i];
                                      return AppSurfaceCard(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    o.title,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleMedium,
                                                  ),
                                                ),
                                                Switch(
                                                  value: o.isActive,
                                                  onChanged: (v) async {
                                                    try {
                                                      await ref
                                                          .read(
                                                            walletOffersRepositoryProvider,
                                                          )
                                                          .setOwnerOfferStatus(
                                                            o.id,
                                                            v,
                                                          );
                                                      await _loadSalonOffers();
                                                    } catch (e) {
                                                      if (context.mounted) {
                                                        AppSnackbar.showError(
                                                          context,
                                                          e,
                                                        );
                                                      }
                                                    }
                                                  },
                                                ),
                                              ],
                                            ),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              children: [
                                                StatusPill(
                                                  label: o.isActive
                                                      ? 'ACTIVE'
                                                      : 'PAUSED',
                                                  color: o.isActive
                                                      ? AppColors.success
                                                      : AppColors.warning,
                                                ),
                                                if (o.couponCode != null)
                                                  StatusPill(
                                                    label: o.couponCode!,
                                                    color: AppColors.primary,
                                                  ),
                                                StatusPill(
                                                  label:
                                                      'Used: ${o.usedCount}${o.usageLimit != null ? '/${o.usageLimit}' : ''}',
                                                  color: AppColors.info,
                                                ),
                                              ],
                                            ),
                                            if (o.minBookingAmount != null ||
                                                o.endDate != null) ...[
                                              const SizedBox(height: 8),
                                              Text(
                                                [
                                                  if (o.minBookingAmount != null)
                                                    'Min: ${CurrencyUtils.formatInr(o.minBookingAmount)}',
                                                  if (o.endDate != null)
                                                    'Ends: ${DateTimeUtils.displayDate(o.endDate)}',
                                                ].join(' • '),
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall,
                                              ),
                                            ],
                                            const SizedBox(height: 10),
                                            Row(
                                              children: [
                                                OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _showOfferPerformance(o),
                                                  icon: const Icon(
                                                    Icons.insights_rounded,
                                                    size: 16,
                                                  ),
                                                  label: const Text('Stats'),
                                                ),
                                                const SizedBox(width: 8),
                                                OutlinedButton.icon(
                                                  style: OutlinedButton.styleFrom(
                                                    foregroundColor:
                                                        AppColors.error,
                                                  ),
                                                  onPressed: () =>
                                                      _deleteOffer(o),
                                                  icon: const Icon(
                                                    Icons.delete_outline_rounded,
                                                    size: 16,
                                                  ),
                                                  label: const Text('Delete'),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showOfferPerformance(OfferModel o) async {
    try {
      final perf = await ref
          .read(walletOffersRepositoryProvider)
          .getOwnerOfferPerformance(o.id);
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
                label: 'Discount Given',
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

  Future<void> _deleteOffer(OfferModel o) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Offer?'),
        content: Text('Delete "${o.title}" permanently?'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(walletOffersRepositoryProvider).deleteOwnerOffer(o.id);
      if (!mounted) return;
      AppSnackbar.showSuccess(context, 'Offer deleted.');
      await _loadSalonOffers();
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }
}
