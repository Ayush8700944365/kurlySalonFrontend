import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/data/repositories/wallet_offers_repository.dart';
import 'package:kurly_saloon/domain/models/wallet_offers_models.dart';

class OffersScreen extends ConsumerStatefulWidget {
  const OffersScreen({super.key, this.salonId, this.salonName});

  final String? salonId;
  final String? salonName;

  @override
  ConsumerState<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends ConsumerState<OffersScreen> {
  final _couponCtrl = TextEditingController();
  bool _loading = true;
  Object? _error;
  bool _backendMissing = false;
  List<OfferModel> _offers = const [];
  String _selectedFilter = 'ALL';
  bool _showExpired = false;
  String? _appliedCoupon;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _backendMissing = false;
    });
    try {
      final list = await ref
          .read(walletOffersRepositoryProvider)
          .getOffers(salonId: widget.salonId);
      if (!mounted) return;
      setState(() {
        if (list == null) {
          _backendMissing = true;
          _offers = const [];
        } else {
          _offers = list;
        }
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

  void _copyOrApply(String code) {
    Clipboard.setData(ClipboardData(text: code));
    setState(() {
      _appliedCoupon = code;
      _couponCtrl.text = code;
    });
    AppSnackbar.showSuccess(
      context,
      'Coupon $code copied. Server validates final eligibility at checkout.',
    );
  }

  List<OfferModel> get _filteredOffers {
    return _offers.where((o) {
      if (!_showExpired && o.isExpired) return false;
      if (_selectedFilter == 'ALL') return true;
      return o.category.toUpperCase() == _selectedFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.salonName != null && widget.salonName!.isNotEmpty
        ? '${widget.salonName} Offers'
        : 'Offers & Coupons';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Refresh offers',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 820,
          child: _loading
              ? const AppLoadingView(message: 'Fetching eligible offers...')
              : _error != null
                  ? ErrorStateView(error: _error!, onRetry: _load)
                  : _backendMissing
                      ? _OffersBackendPendingView(onRetry: _load)
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            children: [
                              AppFormSection(
                                title: 'Apply Coupon Code',
                                subtitle:
                                    'Coupons are validated by the backend for branch, service, and minimum spend rules.',
                                icon: Icons.local_offer_outlined,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _couponCtrl,
                                          textCapitalization:
                                              TextCapitalization.characters,
                                          decoration: const InputDecoration(
                                            hintText: 'Enter coupon code',
                                            prefixIcon: Icon(
                                              Icons
                                                  .confirmation_number_outlined,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      FilledButton(
                                        onPressed: () {
                                          final code =
                                              _couponCtrl.text.trim().toUpperCase();
                                          if (code.isEmpty) {
                                            AppSnackbar.showError(
                                              context,
                                              'Enter a coupon code first.',
                                            );
                                            return;
                                          }
                                          _copyOrApply(code);
                                        },
                                        child: const Text('Copy'),
                                      ),
                                    ],
                                  ),
                                  if (_appliedCoupon != null) ...[
                                    const SizedBox(height: 10),
                                    StatusPill(
                                      label: 'Ready for checkout: $_appliedCoupon',
                                      color: AppColors.success,
                                      icon: Icons.check_circle_outline_rounded,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final entry in const [
                                      ('ALL', 'All'),
                                      ('GLOBAL', 'Global'),
                                      ('SALON', 'Salon'),
                                      ('NEW_CUSTOMER', 'New Customer'),
                                      ('WALLET', 'Wallet'),
                                      ('COIN_REDEMPTION', 'Coins'),
                                    ])
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(right: 8),
                                        child: FilterChip(
                                          label: Text(entry.$2),
                                          selected:
                                              _selectedFilter == entry.$1,
                                          onSelected: (_) => setState(
                                            () => _selectedFilter = entry.$1,
                                          ),
                                        ),
                                      ),
                                    FilterChip(
                                      label: const Text('Include Expired'),
                                      selected: _showExpired,
                                      onSelected: (v) =>
                                          setState(() => _showExpired = v),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              if (_filteredOffers.isEmpty)
                                EmptyStateView(
                                  icon: Icons.discount_outlined,
                                  title: 'No matching offers',
                                  subtitle:
                                      'Try clearing filters or check back for new salon promotions.',
                                  actionLabel: 'Reload',
                                  onAction: _load,
                                )
                              else
                                for (final offer in _filteredOffers) ...[
                                  _OfferCard(
                                    offer: offer,
                                    onCopy: offer.couponCode == null
                                        ? null
                                        : () => _copyOrApply(offer.couponCode!),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                            ],
                          ),
                        ),
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, this.onCopy});

  final OfferModel offer;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final badgeText = offer.discountPercentage != null
        ? '${offer.discountPercentage!.toStringAsFixed(0)}% OFF'
        : offer.fixedDiscount != null
            ? '${CurrencyUtils.formatInr(offer.fixedDiscount)} OFF'
            : offer.category;
    final expired = offer.isExpired || !offer.isActive;

    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusPill(
                label: badgeText,
                color: expired ? AppColors.error : AppColors.primary,
                icon: Icons.local_offer_rounded,
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: offer.category,
                color: AppColors.info,
              ),
              const Spacer(),
              if (expired)
                const StatusPill(
                  label: 'Expired',
                  color: AppColors.error,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            offer.title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (offer.description != null && offer.description!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              offer.description!,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              if (offer.minBookingAmount != null)
                Text(
                  'Min spend: ${CurrencyUtils.formatInr(offer.minBookingAmount)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (offer.maxDiscount != null)
                Text(
                  'Up to ${CurrencyUtils.formatInr(offer.maxDiscount)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (offer.endDate != null)
                Text(
                  'Valid till ${DateTimeUtils.displayDate(offer.endDate)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
          if (offer.couponCode != null && offer.couponCode!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.mintTint,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    offer.couponCode!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                const Spacer(),
                if (onCopy != null && !expired)
                  FilledButton.tonalIcon(
                    onPressed: onCopy,
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Apply Code'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OffersBackendPendingView extends StatelessWidget {
  const _OffersBackendPendingView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      children: [
        AppSurfaceCard(
          child: Column(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.mintTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_offer_outlined,
                  size: 34,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Offers Service Endpoint Pending',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'This screen is integrated with GET /api/offers and GET /api/offers/salon/{id}. Your connected Spring Boot backend returned 404 (not implemented yet). Real offers will load automatically once published.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Check Server Again'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
