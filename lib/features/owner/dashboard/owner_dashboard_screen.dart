import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/currency_utils.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/data/repositories/owner_operations_repository.dart';
import 'package:kurly_saloon/data/repositories/owner_salon_repository.dart';
import 'package:kurly_saloon/domain/models/analytics_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';

class OwnerDashboardScreen extends ConsumerStatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  ConsumerState<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends ConsumerState<OwnerDashboardScreen> {
  DateTime _from = DateTime.now().subtract(const Duration(days: 30));
  DateTime _to = DateTime.now();
  String? _selectedBranchId;
  List<BranchModel> _branches = [];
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
          : await ops.getBranchAnalytics(_selectedBranchId!,
              from: _from, to: _to);
      if (!mounted) return;
      setState(() {
        _branches = branches;
        _summary = summary;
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
    final resp = Responsive.of(context);
    final cols = resp.gridColumns(minCardWidth: 165, maxColumns: 4);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner Analytics'),
        actions: [
          IconButton(
            tooltip: 'Date Range',
            onPressed: _pickRange,
            icon: const Icon(Icons.date_range_rounded),
          ),
          const NotificationBellButton(),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading && _summary == null
            ? const ResponsiveContainer(
                padding: EdgeInsets.all(16),
                child: ShimmerListPlaceholder(count: 4, height: 120),
              )
            : _error != null && _summary == null
                ? ErrorStateView(error: _error!, onRetry: _load)
                : ResponsiveContainer(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${DateTimeUtils.displayShortDate(_from)} – ${DateTimeUtils.displayShortDate(_to)}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                            if (_branches.isNotEmpty)
                              DropdownButton<String?>(
                                value: _selectedBranchId,
                                hint: const Text('All Branches'),
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('All Branches'),
                                  ),
                                  ..._branches.map(
                                    (b) => DropdownMenuItem<String?>(
                                      value: b.id,
                                      child: Text(b.branchName),
                                    ),
                                  ),
                                ],
                                onChanged: (v) {
                                  setState(() => _selectedBranchId = v);
                                  _load();
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_summary != null) ...[
                          _buildResponsiveKpis(cols),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      context.push('/owner/offers'),
                                  icon: const Icon(
                                    Icons.local_offer_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Manage Offers'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      context.push('/owner/earnings'),
                                  icon: const Icon(
                                    Icons.account_balance_wallet_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Earnings Summary'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Booking Outcomes Breakdown',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 18),
                                  SizedBox(
                                    height: 200,
                                    child: BarChart(
                                      BarChartData(
                                        gridData: const FlGridData(show: false),
                                        borderData: FlBorderData(show: false),
                                        titlesData: FlTitlesData(
                                          topTitles: const AxisTitles(
                                            sideTitles:
                                                SideTitles(showTitles: false),
                                          ),
                                          rightTitles: const AxisTitles(
                                            sideTitles:
                                                SideTitles(showTitles: false),
                                          ),
                                          leftTitles: const AxisTitles(
                                            sideTitles: SideTitles(
                                              showTitles: true,
                                              reservedSize: 32,
                                            ),
                                          ),
                                          bottomTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                              showTitles: true,
                                              getTitlesWidget: (val, _) {
                                                const labels = [
                                                  'Done',
                                                  'Pend',
                                                  'Cancel',
                                                  'NoShow',
                                                ];
                                                final i = val.toInt();
                                                if (i < 0 ||
                                                    i >= labels.length) {
                                                  return const SizedBox.shrink();
                                                }
                                                return Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                    top: 6,
                                                  ),
                                                  child: Text(
                                                    labels[i],
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                        barGroups: [
                                          _barGroup(
                                            0,
                                            _summary!.completedBookings
                                                .toDouble(),
                                            AppColors.success,
                                          ),
                                          _barGroup(
                                            1,
                                            _summary!.pendingBookings
                                                .toDouble(),
                                            AppColors.warning,
                                          ),
                                          _barGroup(
                                            2,
                                            _summary!.cancelledBookings
                                                .toDouble(),
                                            AppColors.error,
                                          ),
                                          _barGroup(
                                            3,
                                            _summary!.noShowBookings.toDouble(),
                                            Colors.grey,
                                          ),
                                        ],
                                      ),
                                    ),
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
                                    'Additional Metrics',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Salons: ${_summary!.totalSalons} • Branches: ${_summary!.totalBranches} • Barbers: ${_summary!.totalBarbers}',
                                  ),
                                  Text(
                                    'Refunded: ${CurrencyUtils.formatInr(_summary!.refundedAmount)} • Avg Rating: ${_summary!.averageRating.toStringAsFixed(1)} ★',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildResponsiveKpis(int cols) {
    final cards = [
      _KpiCard(
        label: 'Revenue',
        valueText: CurrencyUtils.formatInr(_summary!.totalRevenue),
        icon: Icons.currency_rupee_rounded,
        color: AppColors.success,
      ),
      _KpiCard(
        label: 'Bookings',
        valueText: '${_summary!.totalBookings}',
        icon: Icons.calendar_today_rounded,
        color: AppColors.primary,
      ),
      _KpiCard(
        label: 'Completed',
        valueText: '${_summary!.completedBookings}',
        icon: Icons.check_circle_outline_rounded,
        color: AppColors.info,
      ),
      _KpiCard(
        label: 'Pending',
        valueText: '${_summary!.pendingBookings}',
        icon: Icons.hourglass_top_rounded,
        color: AppColors.warning,
      ),
    ];
    final effectiveCols = cols.clamp(1, cards.length);
    final rows = <Widget>[];
    for (int i = 0; i < cards.length; i += effectiveCols) {
      if (i > 0) rows.add(const SizedBox(height: 12));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int c = 0; c < effectiveCols; c++) ...[
                if (c > 0) const SizedBox(width: 12),
                if (i + c < cards.length)
                  Expanded(child: cards[i + c])
                else
                  const Expanded(child: SizedBox.shrink()),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  BarChartGroupData _barGroup(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: color,
          width: 24,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.valueText,
    required this.icon,
    required this.color,
  });

  final String label;
  final String valueText;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 12),
            Text(
              valueText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
