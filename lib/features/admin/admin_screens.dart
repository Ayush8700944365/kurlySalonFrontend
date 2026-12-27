import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';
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
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/admin_operations_models.dart';
import 'package:kurly_saloon/domain/models/admin_user_models.dart';
import 'package:kurly_saloon/domain/models/analytics_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/features/admin/admin_shell.dart';

class AdminPlatformScreen extends ConsumerStatefulWidget {
  const AdminPlatformScreen({super.key});

  @override
  ConsumerState<AdminPlatformScreen> createState() =>
      _AdminPlatformScreenState();
}

class _AdminPlatformScreenState extends ConsumerState<AdminPlatformScreen> {
  AnalyticsSummaryModel? _analytics;
  AdminHealthModel? _apiHealth;
  AdminHealthModel? _actuatorHealth;
  List<String> _metricNames = const [];
  String? _selectedMetric;
  ActuatorMetricDetailModel? _metricDetail;
  bool _loadingMetric = false;

  DateTime? _fromDate;
  DateTime? _toDate;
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
    final repo = ref.read(adminRepositoryProvider);
    try {
      final analytics = await repo.getPlatformAnalytics(
        from: _fromDate,
        to: _toDate,
      );
      AdminHealthModel? apiH;
      AdminHealthModel? actH;
      List<String> metricNames = const [];
      try {
        apiH = await repo.getApiHealth();
      } catch (_) {}
      try {
        actH = await repo.getActuatorHealth();
      } catch (_) {}
      try {
        metricNames = await repo.getActuatorMetricNames();
      } catch (_) {}

      final defaultMetric = metricNames.contains('process.uptime')
          ? 'process.uptime'
          : (metricNames.isNotEmpty ? metricNames.first : null);

      if (!mounted) return;
      setState(() {
        _analytics = analytics;
        _apiHealth = apiH;
        _actuatorHealth = actH;
        _metricNames = metricNames;
        _selectedMetric ??= defaultMetric;
        _loading = false;
      });
      if (_selectedMetric != null) {
        await _inspectMetric(_selectedMetric!);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _inspectMetric(String metricName) async {
    setState(() {
      _selectedMetric = metricName;
      _loadingMetric = true;
    });
    try {
      final detail =
          await ref.read(adminRepositoryProvider).getActuatorMetricDetail(
                metricName,
              );
      if (!mounted) return;
      setState(() {
        _metricDetail = detail;
        _loadingMetric = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMetric = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resp = Responsive.of(context);
    final cols = resp.gridColumns(minCardWidth: 185, maxColumns: 4);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Platform Command Center'),
        actions: [
          IconButton(
            tooltip: 'Refresh Telemetry & Analytics',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          ...buildAdminAppBarActions(context),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading && _analytics == null
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: ShimmerListPlaceholder(count: 4, height: 110),
              )
            : _error != null && _analytics == null
                ? ErrorStateView(error: _error!, onRetry: _load)
                : ResponsiveContainer(
                    maxWidth: 1360,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      children: [
                        _buildHealthBanner(),
                        const SizedBox(height: 14),
                        _buildDateFilterBar(context),
                        const SizedBox(height: 14),
                        if (_analytics != null) ...[
                          _buildKpiGrid(context, cols, _analytics!),
                          if (_analytics!.statusBreakdown.isNotEmpty ||
                              _analytics!.revenueByMethod.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _buildBreakdowns(resp, _analytics!),
                          ],
                        ],
                        const SizedBox(height: 16),
                        _buildActuatorExplorer(),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildHealthBanner() {
    final apiUp = _apiHealth?.isUp ?? false;
    final actUp = _actuatorHealth?.isUp ?? false;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.brandHeroGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'KurlySaloon Production Infrastructure',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'MongoDB: ${_apiHealth?.database ?? _actuatorHealth?.database ?? 'Unknown'} • Actuator Metrics Loaded: ${_metricNames.length}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusPill(
                label: 'API ${_apiHealth?.status ?? 'N/A'}',
                color: apiUp ? AppColors.secondaryLight : AppColors.warning,
                pulse: apiUp,
              ),
              StatusPill(
                label: 'Actuator ${_actuatorHealth?.status ?? 'N/A'}',
                color: actUp ? AppColors.secondaryLight : AppColors.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateFilterBar(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _fromDate ?? DateTime.now(),
              firstDate: DateTime(2024),
              lastDate: DateTime(2035),
            );
            if (d != null) {
              setState(() => _fromDate = d);
              await _load();
            }
          },
          icon: const Icon(Icons.today_rounded, size: 16),
          label: Text(
            _fromDate == null
                ? 'From Date'
                : 'From ${DateTimeUtils.displayShortDate(_fromDate)}',
          ),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _toDate ?? _fromDate ?? DateTime.now(),
              firstDate: DateTime(2024),
              lastDate: DateTime(2035),
            );
            if (d != null) {
              setState(() => _toDate = d);
              await _load();
            }
          },
          icon: const Icon(Icons.event_rounded, size: 16),
          label: Text(
            _toDate == null
                ? 'To Date'
                : 'To ${DateTimeUtils.displayShortDate(_toDate)}',
          ),
        ),
        if (_fromDate != null || _toDate != null)
          TextButton.icon(
            onPressed: () {
              setState(() {
                _fromDate = null;
                _toDate = null;
              });
              _load();
            },
            icon: const Icon(Icons.clear_rounded, size: 16),
            label: const Text('Clear Range'),
          ),
      ],
    );
  }

  Widget _buildKpiGrid(
    BuildContext context,
    int cols,
    AnalyticsSummaryModel a,
  ) {
    final cards = [
      _AdminKpi(
        'Platform Revenue',
        CurrencyUtils.formatInr(a.totalRevenue),
        Icons.currency_rupee_rounded,
        AppColors.success,
      ),
      _AdminKpi(
        'Refunded Total',
        CurrencyUtils.formatInr(a.refundedAmount),
        Icons.reply_rounded,
        AppColors.warning,
      ),
      _AdminKpi(
        'Total Bookings',
        '${a.totalBookings}',
        Icons.calendar_today_rounded,
        AppColors.primary,
      ),
      _AdminKpi(
        'Completed Cuts',
        '${a.completedBookings}',
        Icons.check_circle_outline_rounded,
        AppColors.success,
      ),
      _AdminKpi(
        'Pending Bookings',
        '${a.pendingBookings}',
        Icons.pending_actions_rounded,
        AppColors.info,
      ),
      _AdminKpi(
        'Cancelled / No-Show',
        '${a.cancelledBookings + a.noShowBookings}',
        Icons.cancel_outlined,
        AppColors.error,
      ),
      _AdminKpi(
        'Salons & Branches',
        '${a.totalSalons} / ${a.totalBranches}',
        Icons.storefront_rounded,
        AppColors.info,
      ),
      _AdminKpi(
        'Users & Barbers',
        '${a.totalCustomers} / ${a.totalBarbers}',
        Icons.group_rounded,
        AppColors.secondary,
      ),
    ];

    final effCols = cols.clamp(1, cards.length);
    return Column(
      children: [
        for (int i = 0; i < cards.length; i += effCols) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int c = 0; c < effCols; c++) ...[
                  if (c > 0) const SizedBox(width: 12),
                  if (i + c < cards.length)
                    Expanded(child: cards[i + c])
                  else
                    const Expanded(child: SizedBox.shrink()),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBreakdowns(Responsive resp, AnalyticsSummaryModel a) {
    final total = a.totalBookings > 0 ? a.totalBookings : 1;

    final statusSection = AppFormSection(
      title: 'Bookings by Status',
      icon: Icons.pie_chart_outline_rounded,
      children: a.statusBreakdown.isEmpty
          ? const [Text('No booking status breakdown reported.')]
          : a.statusBreakdown.entries
              .map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppKeyValueRow(label: e.key, value: '${e.value}'),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          minHeight: 7,
                          value: (e.value / total).clamp(0.0, 1.0),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
    );

    final methodSection = AppFormSection(
      title: 'Revenue by Payment Method',
      icon: Icons.payments_outlined,
      children: a.revenueByMethod.isEmpty
          ? const [Text('No payment method breakdown reported.')]
          : a.revenueByMethod.entries
              .map(
                (e) => AppKeyValueRow(
                  label: e.key,
                  value: CurrencyUtils.formatInr(e.value),
                  bold: true,
                ),
              )
              .toList(),
    );

    if (resp.isCompact) {
      return Column(
        children: [
          statusSection,
          const SizedBox(height: 12),
          methodSection,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: statusSection),
        const SizedBox(width: 12),
        Expanded(child: methodSection),
      ],
    );
  }

  Widget _buildActuatorExplorer() {
    final keyMetrics = _metricNames.isEmpty
        ? const <String>[]
        : [
            for (final candidate in const [
              'process.uptime',
              'jvm.memory.used',
              'system.cpu.usage',
              'http.server.requests',
            ])
              if (_metricNames.contains(candidate)) candidate,
          ];

    return AppFormSection(
      title: 'Spring Actuator Telemetry (Sec 12)',
      subtitle: 'Inspect live JVM, HTTP request, CPU & uptime metrics',
      icon: Icons.monitor_heart_outlined,
      children: [
        if (_metricNames.isEmpty)
          const Text(
            'No Actuator metric names loaded yet. Ensure /actuator/metrics is reachable with your ADMIN token.',
          )
        else ...[
          if (keyMetrics.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: keyMetrics
                  .map(
                    (m) => ChoiceChip(
                      selected: _selectedMetric == m,
                      label: Text(m),
                      onSelected: (_) => _inspectMetric(m),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
          ],
          DropdownButtonFormField<String>(
            initialValue: _metricNames.contains(_selectedMetric)
                ? _selectedMetric
                : _metricNames.first,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Inspect Any Actuator Metric',
            ),
            items: _metricNames
                .map(
                  (m) => DropdownMenuItem(
                    value: m,
                    child: Text(m, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) _inspectMetric(v);
            },
          ),
          const SizedBox(height: 12),
          if (_loadingMetric)
            const LinearProgressIndicator()
          else if (_metricDetail != null) ...[
            if (_metricDetail!.description != null)
              Text(
                _metricDetail!.description!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: 6),
            for (final meas in _metricDetail!.measurements)
              AppKeyValueRow(
                label: meas.statistic,
                value:
                    '${meas.value.toStringAsFixed(2)}${_metricDetail!.baseUnit != null ? ' ${_metricDetail!.baseUnit}' : ''}',
                bold: true,
              ),
          ],
        ],
      ],
    );
  }
}

class _AdminKpi extends StatelessWidget {
  const _AdminKpi(this.label, this.value, this.icon, this.color);

  final String label;
  final String value;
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
            Icon(icon, color: color),
            const SizedBox(height: 12),
            Text(value, style: Theme.of(context).textTheme.titleLarge),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class AdminSalonsScreen extends ConsumerStatefulWidget {
  const AdminSalonsScreen({super.key});

  @override
  ConsumerState<AdminSalonsScreen> createState() => _AdminSalonsScreenState();
}

class _AdminSalonsScreenState extends ConsumerState<AdminSalonsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  SalonStatus? _filter = SalonStatus.pending;
  List<SalonModel> _salons = [];
  int _page = 0;
  bool _hasNext = false;
  bool _loadingMore = false;
  bool _loading = true;
  Object? _error;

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
      _page = 0;
    });
    try {
      final paged = await ref
          .read(adminRepositoryProvider)
          .getSalonsPaged(status: _filter, page: 0);
      if (mounted) {
        setState(() {
          _salons = paged.content;
          _hasNext = paged.hasNext;
          _page = paged.page;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasNext) return;
    setState(() => _loadingMore = true);
    try {
      final paged = await ref
          .read(adminRepositoryProvider)
          .getSalonsPaged(status: _filter, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _salons = [..._salons, ...paged.content];
        _hasNext = paged.hasNext;
        _page = paged.page;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  List<SalonModel> get _visibleSalons {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _salons;
    return _salons.where((s) {
      return s.name.toLowerCase().contains(q) ||
          (s.city ?? '').toLowerCase().contains(q) ||
          (s.state ?? '').toLowerCase().contains(q) ||
          (s.email ?? '').toLowerCase().contains(q);
    }).toList();
  }

  void _showSalonDetailDialog(SalonModel s) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.name),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusPill(
                  label: s.status.label,
                  color: salonStatusColor(s.status),
                ),
                const SizedBox(height: 10),
                if (s.description != null && s.description!.isNotEmpty) ...[
                  Text(s.description!),
                  const SizedBox(height: 10),
                ],
                AppKeyValueRow(label: 'Salon ID', value: s.id),
                if (s.email != null) AppKeyValueRow(label: 'Email', value: s.email!),
                if (s.phone != null) AppKeyValueRow(label: 'Phone', value: s.phone!),
                AppKeyValueRow(
                  label: 'Location',
                  value: [s.address, s.city, s.state, s.pincode]
                      .where((e) => e != null && e.isNotEmpty)
                      .join(', '),
                ),
                if (s.latitude != null && s.longitude != null)
                  AppKeyValueRow(
                    label: 'Coordinates',
                    value:
                        '${s.latitude!.toStringAsFixed(4)}, ${s.longitude!.toStringAsFixed(4)}',
                  ),
                AppKeyValueRow(
                  label: 'Hours',
                  value:
                      '${DateTimeUtils.formatTimeString(s.openingTime)} – ${DateTimeUtils.formatTimeString(s.closingTime)}',
                ),
                AppKeyValueRow(
                  label: 'Rating',
                  value: '${s.rating.toStringAsFixed(1)} (${s.totalReviews} reviews)',
                ),
              ],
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
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(adminRepositoryProvider);
    final resp = Responsive.of(context);
    final cols = resp.gridColumns(minCardWidth: 340, maxColumns: 3);
    final visible = _visibleSalons;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Salon Moderation'),
        actions: [
          IconButton(
            tooltip: 'Refresh Salons',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          ...buildAdminAppBarActions(context),
        ],
      ),
      body: Column(
        children: [
          ResponsiveContainer(
            maxWidth: 1360,
            padding: EdgeInsets.fromLTRB(
              resp.horizontalPadding,
              10,
              resp.horizontalPadding,
              4,
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 220, maxWidth: 360),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Search salon, city, email...',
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
                FilterChip(
                  selected: _filter == null,
                  label: const Text('All'),
                  onSelected: (_) {
                    setState(() => _filter = null);
                    _load();
                  },
                ),
                for (final s in SalonStatus.values)
                  FilterChip(
                    selected: _filter == s,
                    label: Text(s.label),
                    onSelected: (_) {
                      setState(() => _filter = s);
                      _load();
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: ShimmerListPlaceholder(count: 4, height: 110),
                  )
                : _error != null
                    ? ErrorStateView(error: _error!, onRetry: _load)
                    : visible.isEmpty
                        ? const EmptyStateView(
                            icon: Icons.verified_outlined,
                            title: 'No Salons',
                            subtitle: 'No salons match this filter or search.',
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ResponsiveContainer(
                              maxWidth: 1360,
                              child: ListView(
                                padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.sm),
                                children: [
                                  for (int i = 0;
                                      i < visible.length;
                                      i += cols) ...[
                                    if (i > 0) const SizedBox(height: 12),
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          for (int c = 0; c < cols; c++) ...[
                                            if (c > 0)
                                              const SizedBox(width: 12),
                                            if (i + c < visible.length)
                                              Expanded(
                                                child: _buildSalonCard(
                                                  context,
                                                  repo,
                                                  visible[i + c],
                                                ),
                                              )
                                            else
                                              const Expanded(
                                                child: SizedBox.shrink(),
                                              ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                  if (_hasNext) ...[
                                    const SizedBox(height: 14),
                                    Center(
                                      child: OutlinedButton(
                                        onPressed:
                                            _loadingMore ? null : _loadMore,
                                        child: Text(_loadingMore
                                            ? 'Loading...'
                                            : 'Load More Salons'),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalonCard(
    BuildContext context,
    AdminRepository repo,
    SalonModel s,
  ) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showSalonDetailDialog(s),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusPill(
                    label: s.status.label,
                    color: salonStatusColor(s.status),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [s.city, s.state, s.email]
                    .where((e) => e != null && e.isNotEmpty)
                    .join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SalonStatus.values
                    .where((st) => st != s.status)
                    .map(
                      (st) => OutlinedButton(
                        onPressed: () async {
                          try {
                            await repo.updateSalonStatus(s.id, st);
                            if (context.mounted) {
                              AppSnackbar.showSuccess(
                                context,
                                'Status updated to ${st.label}',
                              );
                            }
                            await _load();
                          } catch (e) {
                            if (context.mounted) AppSnackbar.showError(context, e);
                          }
                        },
                        child: Text('Mark ${st.label}'),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  UserRole? _roleFilter;
  List<AdminUserModel> _users = [];
  int _page = 0;
  bool _hasNext = false;
  bool _loadingMore = false;
  bool _loading = true;
  Object? _error;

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
      _page = 0;
    });
    try {
      final paged = await ref.read(adminRepositoryProvider).getUsersPaged(page: 0);
      if (mounted) {
        setState(() {
          _users = paged.content;
          _hasNext = paged.hasNext;
          _page = paged.page;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasNext) return;
    setState(() => _loadingMore = true);
    try {
      final paged = await ref
          .read(adminRepositoryProvider)
          .getUsersPaged(page: _page + 1);
      if (!mounted) return;
      setState(() {
        _users = [..._users, ...paged.content];
        _hasNext = paged.hasNext;
        _page = paged.page;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  List<AdminUserModel> get _filteredUsers {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _users.where((u) {
      if (_roleFilter != null && u.role != _roleFilter) return false;
      if (q.isEmpty) return true;
      return u.name.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.phone.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _confirmDeleteUser(AdminUserModel u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete User?'),
        content: Text('Delete user "${u.name}" (${u.email})? This cannot be undone.'),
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
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).deleteUser(u.id);
      if (mounted) AppSnackbar.showSuccess(context, 'User deleted.');
      await _load();
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    }
  }

  Future<void> _openUserForm([AdminUserModel? existing]) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final passCtrl = TextEditingController();
    var role = existing?.role ?? UserRole.customer;
    var active = existing?.active ?? true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(existing == null ? 'Create User' : 'Edit User'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      validator: (v) => Validators.requiredText(v, 'Name'),
                      decoration: const InputDecoration(labelText: 'Name'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: emailCtrl,
                      validator: Validators.email,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      validator: Validators.tenDigitPhone,
                      decoration: const InputDecoration(
                        labelText: 'Phone (10 digits)',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<UserRole>(
                      initialValue: role,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: UserRole.values
                          .map(
                            (r) =>
                                DropdownMenuItem(value: r, child: Text(r.label)),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setDlgState(() => role = v ?? UserRole.customer),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: passCtrl,
                      obscureText: true,
                      validator: existing == null
                          ? (v) => Validators.password(v, min: 8)
                          : null,
                      decoration: InputDecoration(
                        labelText: existing == null
                            ? 'Password (min 8)'
                            : 'New Password (optional)',
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active'),
                      value: active,
                      onChanged: (v) => setDlgState(() => active = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  final repo = ref.read(adminRepositoryProvider);
                  final model = AdminUserModel(
                    id: existing?.id ?? '',
                    name: nameCtrl.text.trim(),
                    email: emailCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    role: role,
                    active: active,
                  );
                  if (existing == null) {
                    await repo.createUser(model, passCtrl.text);
                  } else {
                    await repo.updateUser(
                      existing.id,
                      model,
                      password: passCtrl.text.isEmpty ? null : passCtrl.text,
                    );
                  }
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    AppSnackbar.showSuccess(ctx, 'User saved');
                  }
                  await _load();
                } catch (e) {
                  if (ctx.mounted) AppSnackbar.showError(ctx, e);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    passCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resp = Responsive.of(context);
    final cols = resp.gridColumns(minCardWidth: 340, maxColumns: 3);
    final visible = _filteredUsers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Users & Access Directory'),
        actions: [
          IconButton(
            tooltip: 'Refresh Users',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          ...buildAdminAppBarActions(context),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openUserForm(),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('New User'),
      ),
      body: Column(
        children: [
          ResponsiveContainer(
            maxWidth: 1360,
            padding: EdgeInsets.fromLTRB(
              resp.horizontalPadding,
              10,
              resp.horizontalPadding,
              4,
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 220, maxWidth: 360),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Search name, email, phone...',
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
                FilterChip(
                  selected: _roleFilter == null,
                  label: const Text('All Roles'),
                  onSelected: (_) => setState(() => _roleFilter = null),
                ),
                for (final r in UserRole.values)
                  FilterChip(
                    selected: _roleFilter == r,
                    label: Text(r.label),
                    onSelected: (_) => setState(() => _roleFilter = r),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: ShimmerListPlaceholder(count: 4, height: 84),
                  )
                : _error != null
                    ? ErrorStateView(error: _error!, onRetry: _load)
                    : visible.isEmpty
                        ? const EmptyStateView(
                            icon: Icons.group_off_outlined,
                            title: 'No Matching Users',
                            subtitle: 'Adjust filters or create a new user account.',
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ResponsiveContainer(
                              maxWidth: 1360,
                              child: ListView(
                                padding:
                                    const EdgeInsets.fromLTRB(0, 8, 0, 92),
                                children: [
                                  for (int i = 0;
                                      i < visible.length;
                                      i += cols) ...[
                                    if (i > 0) const SizedBox(height: 10),
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          for (int c = 0; c < cols; c++) ...[
                                            if (c > 0)
                                              const SizedBox(width: 10),
                                            if (i + c < visible.length)
                                              Expanded(
                                                child: _buildUserCard(
                                                    visible[i + c]),
                                              )
                                            else
                                              const Expanded(
                                                child: SizedBox.shrink(),
                                              ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                  if (_hasNext) ...[
                                    const SizedBox(height: 14),
                                    Center(
                                      child: OutlinedButton(
                                        onPressed:
                                            _loadingMore ? null : _loadMore,
                                        child: Text(_loadingMore
                                            ? 'Loading...'
                                            : 'Load More Users'),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(AdminUserModel u) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    u.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                StatusPill(
                  label: u.active ? 'ACTIVE' : 'INACTIVE',
                  color: u.active ? AppColors.success : AppColors.warning,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${u.email} • ${u.phone}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusPill(label: u.role.label, color: AppColors.primary),
                OutlinedButton.icon(
                  onPressed: () =>
                      context.go('/admin/finance?customerId=${u.id}'),
                  icon: const Icon(Icons.account_balance_wallet_outlined,
                      size: 15),
                  label: const Text('Wallet / Coins'),
                ),
                IconButton(
                  tooltip: 'Edit User',
                  onPressed: () => _openUserForm(u),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete User',
                  onPressed: () => _confirmDeleteUser(u),
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
