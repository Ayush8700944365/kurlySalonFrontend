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
import 'package:kurly_saloon/core/widgets/salon_avatar_image.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/domain/models/service_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:kurly_saloon/features/customer/booking/booking_flow_sheet.dart';
import 'package:kurly_saloon/features/customer/salon_detail/salon_detail_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class SalonDetailScreen extends ConsumerStatefulWidget {
  const SalonDetailScreen({
    super.key,
    required this.salonId,
    this.initialSalon,
  });

  final String salonId;
  final SalonModel? initialSalon;

  @override
  ConsumerState<SalonDetailScreen> createState() => _SalonDetailScreenState();
}

class _SalonDetailScreenState extends ConsumerState<SalonDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _launchCall(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      AppSnackbar.showInfo(context, 'Phone: $phone');
    }
  }

  Future<void> _launchDirections(double lat, double lng, String label) async {
    final uri = Uri.parse(
      'geo:$lat,$lng?q=$lat,$lng(${Uri.encodeComponent(label)})',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      final webUri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
      );
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openBooking({
    PublicBranchServiceModel? preselectedService,
    BarberModel? preselectedBarber,
  }) async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) {
      final goSignIn = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Sign In to Book'),
          content: const Text(
            'Create a quick customer account or sign in to reserve a slot and track your live queue position.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Continue Browsing'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Sign In'),
            ),
          ],
        ),
      );
      if (goSignIn == true && mounted) {
        context.go('/login');
      }
      return;
    }

    if (auth.role != UserRole.customer) {
      AppSnackbar.showInfo(
        context,
        'Customer bookings require a Customer account.',
      );
      return;
    }

    final detail = ref.read(
      salonDetailProvider((id: widget.salonId, salon: widget.initialSalon)),
    );
    final branch = detail.selectedBranch;
    if (branch == null) {
      AppSnackbar.showInfo(context, 'No active branch selected.');
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BookingFlowSheet(
        salon: detail.salon!,
        branch: branch,
        services: detail.services,
        initialService: preselectedService,
        initialBarber: preselectedBarber,
      ),
    );
    ref
        .read(
          salonDetailProvider((id: widget.salonId, salon: widget.initialSalon))
              .notifier,
        )
        .refreshBranchData();
  }

  @override
  Widget build(BuildContext context) {
    final arg = (id: widget.salonId, salon: widget.initialSalon);
    final state = ref.watch(salonDetailProvider(arg));
    final salon = state.salon;
    final branch = state.selectedBranch;
    final resp = Responsive.of(context);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: state.isLoading && salon == null
          ? const Center(child: CircularProgressIndicator())
          : state.error != null && salon == null
              ? ErrorStateView(
                  error: state.error!,
                  onRetry: () =>
                      ref.read(salonDetailProvider(arg).notifier).load(),
                )
              : NestedScrollView(
                  headerSliverBuilder: (context, _) => [
                    SliverAppBar(
                      expandedHeight: 236,
                      pinned: true,
                      stretch: true,
                      backgroundColor: AppColors.primaryDark,
                      foregroundColor: Colors.white,
                      flexibleSpace: FlexibleSpaceBar(
                        titlePadding: const EdgeInsetsDirectional.only(
                          start: 56,
                          bottom: 58,
                          end: 16,
                        ),
                        title: Text(
                          salon?.name ?? 'Salon',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        background: Container(
                          decoration: const BoxDecoration(
                            gradient: AppColors.brandHeroGradient,
                          ),
                          child: SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 48, 20, 62),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Hero(
                                    tag: 'salon-avatar-${widget.salonId}',
                                    child: SalonAvatarImage(
                                      name: salon?.name ?? 'Salon',
                                      imageUrl: salon?.imageUrl,
                                      size: 72,
                                      borderRadius: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            StatusPill(
                                              label: (branch?.isOpen ??
                                                      salon?.isOpen ??
                                                      false)
                                                  ? 'OPEN NOW'
                                                  : 'CLOSED',
                                              color: (branch?.isOpen ??
                                                      salon?.isOpen ??
                                                      false)
                                                  ? AppColors.success
                                                  : AppColors.error,
                                              pulse: branch?.isOpen ??
                                                  salon?.isOpen ??
                                                  false,
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.white
                                                    .withValues(alpha: 0.16),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.star_rounded,
                                                    color:
                                                        AppColors.secondaryLight,
                                                    size: 14,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    '${(salon?.rating ?? 0).toStringAsFixed(1)} (${salon?.totalReviews ?? 0})',
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        if ((salon?.description ?? '')
                                            .isNotEmpty)
                                          Text(
                                            salon!.description!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      bottom: TabBar(
                        controller: _tabController,
                        labelColor: AppColors.secondaryLight,
                        unselectedLabelColor: Colors.white70,
                        indicatorColor: AppColors.secondaryLight,
                        tabs: const [
                          Tab(text: 'Services'),
                          Tab(text: 'Barbers'),
                          Tab(text: 'Live Queue'),
                          Tab(text: 'Reviews'),
                        ],
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ResponsiveContainer(
                        padding: EdgeInsets.fromLTRB(
                          resp.horizontalPadding,
                          14,
                          resp.horizontalPadding,
                          8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (state.branches.isNotEmpty) ...[
                              Text(
                                'Branches (${state.branches.length})',
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              const SizedBox(height: 8),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: state.branches.map((b) {
                                    final selected = b.id == branch?.id;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ChoiceChip(
                                        selected: selected,
                                        label: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            PulseLiveDot(
                                              color: b.isOpen
                                                  ? AppColors.success
                                                  : AppColors.error,
                                              size: 7,
                                              animate: b.isOpen,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(b.branchName),
                                          ],
                                        ),
                                        onSelected: (_) => ref
                                            .read(
                                              salonDetailProvider(arg).notifier,
                                            )
                                            .selectBranch(b.id),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                            if (branch != null) ...[
                              const SizedBox(height: 10),
                              Card(
                                color: cs.surfaceContainerHighest
                                    .withValues(alpha: 0.4),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              [branch.address, branch.city]
                                                  .where(
                                                    (e) =>
                                                        e != null &&
                                                        e.isNotEmpty,
                                                  )
                                                  .join(', '),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Hours: ${DateTimeUtils.formatTimeString(branch.openingTime)} – ${DateTimeUtils.formatTimeString(branch.closingTime)}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (branch.phone != null &&
                                          branch.phone!.isNotEmpty)
                                        IconButton.filledTonal(
                                          tooltip: 'Call Branch',
                                          onPressed: () =>
                                              _launchCall(branch.phone!),
                                          icon: const Icon(Icons.call_rounded),
                                        ),
                                      if (branch.latitude != null &&
                                          branch.longitude != null) ...[
                                        const SizedBox(width: 6),
                                        IconButton.filledTonal(
                                          tooltip: 'Directions',
                                          onPressed: () => _launchDirections(
                                            branch.latitude!,
                                            branch.longitude!,
                                            branch.branchName,
                                          ),
                                          icon: const Icon(
                                            Icons.directions_rounded,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.info_outline_rounded,
                                      size: 17,
                                    ),
                                    label: const Text('Branch Details'),
                                    onPressed: () => context.push(
                                      '/salon/${widget.salonId}/branch',
                                      extra: {
                                        'branch': branch,
                                        'salonName': salon?.name,
                                      },
                                    ),
                                  ),
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.local_offer_outlined,
                                      size: 17,
                                    ),
                                    label: const Text('Salon Offers'),
                                    onPressed: () => context.push(
                                      '/offers',
                                      extra: {
                                        'salonId': widget.salonId,
                                        'salonName': salon?.name,
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                  body: state.isBranchLoading
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: ShimmerListPlaceholder(count: 4, height: 96),
                        )
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _ServicesTab(
                              services: state.services,
                              onBookService: (srv) =>
                                  _openBooking(preselectedService: srv),
                            ),
                            _BarbersTab(
                              barbers: state.barbers,
                              salonId: widget.salonId,
                              onBookBarber: (b) =>
                                  _openBooking(preselectedBarber: b),
                            ),
                            _QueueTab(
                              state: state,
                              onRefresh: () => ref
                                  .read(salonDetailProvider(arg).notifier)
                                  .refreshBranchData(),
                            ),
                            _ReviewsTab(
                              salonReviews: state.salonReviews,
                              branchReviews: state.branchReviews,
                            ),
                          ],
                        ),
                ),
      bottomNavigationBar: branch == null
          ? null
          : SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  resp.horizontalPadding,
                  8,
                  resp.horizontalPadding,
                  12,
                ),
                child: FilledButton.icon(
                  onPressed:
                      state.services.isEmpty ? null : () => _openBooking(),
                  icon: const Icon(Icons.calendar_today_rounded, size: 18),
                  label: Text(
                    branch.isOpen
                        ? 'Book Slot or Walk-In • ${branch.branchName}'
                        : 'Pre-Book Appointment • ${branch.branchName}',
                  ),
                ),
              ),
            ),
    );
  }
}

class _ServicesTab extends StatelessWidget {
  const _ServicesTab({
    required this.services,
    required this.onBookService,
  });

  final List<PublicBranchServiceModel> services;
  final void Function(PublicBranchServiceModel) onBookService;

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) {
      return const EmptyStateView(
        icon: Icons.design_services_outlined,
        title: 'No Services Listed Yet',
        subtitle: 'Select another branch or check back soon.',
      );
    }

    final categories = <String, List<PublicBranchServiceModel>>{};
    for (final s in services) {
      categories.putIfAbsent(s.category, () => []).add(s);
    }

    return ResponsiveContainer(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          for (final entry in categories.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Text(
                entry.key,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ...entry.value.asMap().entries.map((item) {
              final s = item.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: StaggeredEntrance(
                  index: item.key,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.serviceName,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                if (s.description != null &&
                                    s.description!.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    s.description!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Text(
                                      CurrencyUtils.formatInr(s.price),
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Icon(
                                      Icons.timer_outlined,
                                      size: 14,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${s.durationMinutes} min',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton.tonal(
                            onPressed:
                                s.isAvailable ? () => onBookService(s) : null,
                            child: Text(s.isAvailable ? 'Book' : 'Paused'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class _BarbersTab extends StatelessWidget {
  const _BarbersTab({
    required this.barbers,
    required this.salonId,
    required this.onBookBarber,
  });

  final List<BarberModel> barbers;
  final String salonId;
  final void Function(BarberModel) onBookBarber;

  @override
  Widget build(BuildContext context) {
    if (barbers.isEmpty) {
      return const EmptyStateView(
        icon: Icons.person_search_outlined,
        title: 'No Stylists Assigned',
        subtitle: 'No barbers are currently assigned to this branch.',
      );
    }

    return ResponsiveContainer(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 90),
        itemCount: barbers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final b = barbers[index];
          final statusColor = barberLiveStatusColor(b.liveStatus);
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
                        SalonAvatarImage(
                          name: b.name,
                          imageUrl: b.profileImageUrl,
                          size: 54,
                          isCircle: true,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                b.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${b.experienceYears} yrs experience',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        StatusPill(
                          label: b.liveStatus.label,
                          color: statusColor,
                          pulse: b.liveStatus == BarberLiveStatusValue.available ||
                              b.liveStatus == BarberLiveStatusValue.onDuty,
                        ),
                      ],
                    ),
                    if (b.specializations.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: b.specializations
                            .map(
                              (s) => Chip(
                                label: Text(s, style: const TextStyle(fontSize: 12)),
                                visualDensity: VisualDensity.compact,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    if (b.bio != null && b.bio!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        b.bio!,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => context.push(
                            '/salon/$salonId/barber',
                            extra: {'barber': b, 'salonId': salonId},
                          ),
                          icon: const Icon(Icons.person_outline_rounded, size: 17),
                          label: const Text('Profile'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => onBookBarber(b),
                          icon: const Icon(Icons.event_available_rounded, size: 17),
                          label: const Text('Book with Stylist'),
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
  }
}

class _QueueTab extends StatelessWidget {
  const _QueueTab({required this.state, required this.onRefresh});

  final SalonDetailState state;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final queue = state.queue;
    if (queue == null) {
      return EmptyStateView(
        icon: Icons.groups_outlined,
        title: 'Queue Unavailable',
        subtitle: 'Tap refresh to load the live chair queue.',
        actionLabel: 'Refresh Queue',
        onAction: onRefresh,
      );
    }

    return ResponsiveContainer(
      child: RefreshIndicator(
        onRefresh: () async => onRefresh(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 90),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: _QueueStat(
                        label: 'Waiting',
                        value: queue.totalWaiting,
                        color: AppColors.warning,
                      ),
                    ),
                    Expanded(
                      child: _QueueStat(
                        label: 'In Chair',
                        value: queue.inProgressCount,
                        color: AppColors.info,
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: onRefresh,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (queue.barberQueues.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No active barber queues right now.')),
              )
            else
              ...queue.barberQueues.map(
                (bq) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      title: Text(
                        bq.barberName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        '${bq.waitingCount} waiting • ${bq.inProgressCount} in progress • ~${bq.estimatedWaitMinutes} min wait',
                      ),
                      trailing: StatusPill(
                        label: bq.liveStatus.label,
                        color: barberLiveStatusColor(bq.liveStatus),
                        pulse: bq.liveStatus == BarberLiveStatusValue.available,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QueueStat extends StatelessWidget {
  const _QueueStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedNumberCounter(
          value: value,
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(color: color),
        ),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _ReviewsTab extends StatelessWidget {
  const _ReviewsTab({
    required this.salonReviews,
    required this.branchReviews,
  });

  final List<dynamic> salonReviews;
  final List<dynamic> branchReviews;

  @override
  Widget build(BuildContext context) {
    final items = branchReviews.isNotEmpty ? branchReviews : salonReviews;
    if (items.isEmpty) {
      return const EmptyStateView(
        icon: Icons.reviews_outlined,
        title: 'No Reviews Yet',
        subtitle: 'Be the first to review after completing a service!',
      );
    }

    return ResponsiveContainer(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 90),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final r = items[index];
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
                          r.customerName ?? 'Customer',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Row(
                        children: List.generate(
                          5,
                          (i) => Icon(
                            i < r.rating
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 16,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (r.comment != null && r.comment!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(r.comment!),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    DateTimeUtils.relativeTime(r.createdAt),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
