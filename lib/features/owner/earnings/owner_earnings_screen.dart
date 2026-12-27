import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/app_ui_kit.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/data/repositories/owner_operations_repository.dart';
import 'package:kurly_saloon/data/repositories/owner_salon_repository.dart';
import 'package:kurly_saloon/domain/models/analytics_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';

class OwnerEarningsScreen extends ConsumerStatefulWidget {
  const OwnerEarningsScreen({super.key});

  @override
  ConsumerState<OwnerEarningsScreen> createState() =>
      _OwnerEarningsScreenState();
}

class _OwnerEarningsScreenState extends ConsumerState<OwnerEarningsScreen> {
  DateTime _from = DateTime.now().subtract(const Duration(days: 30));
  DateTime _to = DateTime.now();
  String? _selectedBranchId;
  List<BranchModel> _branches = const [];
  AnalyticsSummaryModel? _summary;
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
      final branches =
          await ref.read(ownerSalonRepositoryProvider).getOwnerBranches();
      final ops = ref.read(ownerOperationsRepositoryProvider);
      final summary = _selectedBranchId == null
          ? await ops.getOwnerSummary(from: _from, to: _to)
          : await ops.getBranchAnalytics(
              _selectedBranchId!,
              from: _from,
              to: _to,
            );
      if (!mounted) return;
      setState(() {
        _branches = branches;
        _summary = summary;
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

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (range != null) {
      setState(() {
        _from = range.start;
        _to = range.end;
      });
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final netRevenue =
        (_summary?.totalRevenue ?? 0) - (_summary?.refundedAmount ?? 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings & Payout Summary'),
        actions: [
          IconButton(
            tooltip: 'Filter date range',
            onPressed: _pickRange,
            icon: const Icon(Icons.date_range_rounded),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 820,
          child: _loading && _summary == null
              ? const AppLoadingView(message: 'Loading revenue analytics...')
              : _error != null && _summary == null
                  ? ErrorStateView(error: _error!, onRetry: _load)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding:
                            const EdgeInsets.symmetric(vertical: AppSpacing.md),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${DateTimeUtils.displayShortDate(_from)} - ${DateTimeUtils.displayShortDate(_to)}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                              if (_branches.isNotEmpty)
                                Flexible(
                                  child: DropdownButtonFormField<String?>(
                                    initialValue: _selectedBranchId,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Branch',
                                      isDense: true,
                                    ),
                                    items: [
                                      const DropdownMenuItem<String?>(
                                        value: null,
                                        child: Text('All Branches'),
                                      ),
                                      ..._branches.map(
                                        (b) => DropdownMenuItem<String?>(
                                          value: b.id,
                                          child: Text(
                                            b.branchName,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ],
                                    onChanged: (v) {
                                      setState(() => _selectedBranchId = v);
                                      _load();
                                    },
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (_summary != null) ...[
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              decoration: BoxDecoration(
                                gradient: AppColors.brandHeroGradient,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.xl),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Net Earnings (${_selectedBranchId == null ? 'All Branches' : 'Selected Branch'})',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(color: Colors.white),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    CurrencyUtils.formatInr(netRevenue),
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineLarge
                                        ?.copyWith(color: Colors.white),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Gross ${CurrencyUtils.formatInr(_summary!.totalRevenue)} • Refunds ${CurrencyUtils.formatInr(_summary!.refundedAmount)}',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppFormSection(
                              title: 'Revenue & Booking Breakdown',
                              icon: Icons.analytics_outlined,
                              children: [
                                AppKeyValueRow(
                                  label: 'Gross Booking Revenue',
                                  value: CurrencyUtils.formatInr(
                                    _summary!.totalRevenue,
                                  ),
                                ),
                                AppKeyValueRow(
                                  label: 'Total Refunds Issued',
                                  value: CurrencyUtils.formatInr(
                                    _summary!.refundedAmount,
                                  ),
                                  valueColor: AppColors.error,
                                ),
                                AppKeyValueRow(
                                  label: 'Completed Services',
                                  value: '${_summary!.completedBookings}',
                                  valueColor: AppColors.success,
                                ),
                                AppKeyValueRow(
                                  label: 'Pending / Cancelled / No-Show',
                                  value:
                                      '${_summary!.pendingBookings} / ${_summary!.cancelledBookings} / ${_summary!.noShowBookings}',
                                ),
                                AppKeyValueRow(
                                  label: 'Average Rating',
                                  value:
                                      '${_summary!.averageRating.toStringAsFixed(1)} ★',
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppFormSection(
                              title: 'Payment Method Breakdown',
                              subtitle:
                                  'Derived from /api/analytics revenueByPaymentMethod',
                              icon: Icons.payments_outlined,
                              children: _summary!.revenueByMethod.isEmpty
                                  ? const [
                                      Text(
                                        'No payment-method breakdown returned for this range.',
                                      ),
                                    ]
                                  : _summary!.revenueByMethod.entries
                                      .map(
                                        (e) => AppKeyValueRow(
                                          label: e.key,
                                          value:
                                              CurrencyUtils.formatInr(e.value),
                                        ),
                                      )
                                      .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
        ),
      ),
    );
  }
}
