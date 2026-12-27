import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/services/smart_eta_service.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/empty_error_views.dart';
import 'package:kurly_saloon/core/widgets/notification_bell_button.dart';
import 'package:kurly_saloon/core/widgets/salon_avatar_image.dart';
import 'package:kurly_saloon/core/widgets/server_config_sheet.dart';
import 'package:kurly_saloon/core/widgets/status_badges.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:kurly_saloon/features/customer/explore/explore_provider.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  late final TextEditingController _searchCtrl;
  late final ScrollController _scrollCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _scrollCtrl = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 260) {
      ref.read(exploreProvider.notifier).loadMore();
    }
  }

  Future<void> _showCityPicker() async {
    final ctrl =
        TextEditingController(text: ref.read(exploreProvider).filter.city);
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Filter by City'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'City name',
                hintText: 'e.g. Bengaluru, Mumbai, Delhi',
                prefixIcon: Icon(Icons.location_city_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Bengaluru', 'Mumbai', 'Delhi', 'Pune', 'Hyderabad']
                  .map(
                    (c) => ActionChip(
                      label: Text(c),
                      onPressed: () => Navigator.of(ctx).pop(c),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(''),
            child: const Text('Clear'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (selected != null) {
      final f = ref.read(exploreProvider).filter;
      ref.read(exploreProvider.notifier).updateFilter(f.copyWith(city: selected));
    }
  }

  @override
  Widget build(BuildContext context) {
    final explore = ref.watch(exploreProvider);
    final auth = ref.watch(authProvider);
    final resp = Responsive.of(context);
    final cs = Theme.of(context).colorScheme;
    final cols = resp.gridColumns(minCardWidth: 330, maxColumns: 3);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(exploreProvider.notifier).refresh(),
        child: CustomScrollView(
          controller: _scrollCtrl,
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.brandHeroGradient,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(30),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: ResponsiveContainer(
                    padding: EdgeInsets.fromLTRB(
                      resp.horizontalPadding,
                      12,
                      resp.horizontalPadding,
                      22,
                    ),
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
                                    auth.isAuthenticated
                                        ? 'Hello, ${auth.session!.name.split(' ').first}'
                                        : 'KurlySaloon',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(color: Colors.white),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Discover stylists, live queues & instant slots',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: Colors.white
                                              .withValues(alpha: 0.8),
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Server Settings',
                              onPressed: () => showServerConfigSheet(context),
                              icon: const Icon(
                                Icons.dns_outlined,
                                color: Colors.white70,
                              ),
                            ),
                            if (auth.isAuthenticated)
                              const NotificationBellButton(lightIcon: true)
                            else
                              FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.secondaryLight,
                                  foregroundColor: AppColors.primaryDark,
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                ),
                                onPressed: () => context.go('/login'),
                                child: const Text('Sign In'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _searchCtrl,
                          onChanged: (v) =>
                              ref.read(exploreProvider.notifier).setQuery(v),
                          style: const TextStyle(color: Colors.black87),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white,
                            hintText: 'Search salons, haircuts, beard, spa...',
                            hintStyle: const TextStyle(color: Colors.black45),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.primary,
                            ),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      ref
                                          .read(exploreProvider.notifier)
                                          .setQuery('');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        if (explore.locationNotice != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            explore.locationNotice!,
                            style: const TextStyle(
                              color: AppColors.secondaryLight,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: ResponsiveContainer(
                padding: EdgeInsets.fromLTRB(
                  resp.horizontalPadding,
                  14,
                  resp.horizontalPadding,
                  6,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ActionChip(
                        avatar: explore.isLocating
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                explore.filter.hasLocation
                                    ? Icons.gps_fixed_rounded
                                    : Icons.my_location_rounded,
                                size: 17,
                                color: explore.filter.hasLocation
                                    ? AppColors.success
                                    : null,
                              ),
                        label: Text(
                          explore.filter.hasLocation ? 'GPS Near Me' : 'Near Me',
                        ),
                        onPressed: () {
                          if (explore.filter.hasLocation) {
                            ref
                                .read(exploreProvider.notifier)
                                .clearGpsLocation();
                          } else {
                            ref
                                .read(exploreProvider.notifier)
                                .detectGpsLocation();
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        avatar: const Icon(Icons.location_city_rounded, size: 17),
                        label: Text(
                          explore.filter.city.isEmpty
                              ? 'All Cities'
                              : explore.filter.city,
                        ),
                        onPressed: _showCityPicker,
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        selected: explore.filter.onlyOpen,
                        label: const Text('Open Now'),
                        avatar: Icon(
                          Icons.bolt_rounded,
                          size: 17,
                          color: explore.filter.onlyOpen
                              ? AppColors.success
                              : cs.onSurfaceVariant,
                        ),
                        onSelected: (v) => ref
                            .read(exploreProvider.notifier)
                            .updateFilter(explore.filter.copyWith(onlyOpen: v)),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        selected: explore.filter.minRating == 4.0,
                        label: const Text('4.0★ & Up'),
                        onSelected: (v) => ref
                            .read(exploreProvider.notifier)
                            .updateFilter(
                              v
                                  ? explore.filter.copyWith(minRating: 4.0)
                                  : explore.filter
                                      .copyWith(clearMinRating: true),
                            ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        selected: explore.filter.sortBy == 'queueWait',
                        avatar: const Icon(Icons.timer_outlined, size: 16),
                        label: const Text('Fastest Queue'),
                        onSelected: (_) => ref
                            .read(exploreProvider.notifier)
                            .updateFilter(
                              explore.filter.copyWith(sortBy: 'queueWait'),
                            ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        selected: explore.filter.sortBy == 'rating',
                        label: const Text('Top Rated'),
                        onSelected: (_) => ref
                            .read(exploreProvider.notifier)
                            .updateFilter(
                              explore.filter.copyWith(sortBy: 'rating'),
                            ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        selected: explore.filter.sortBy == 'name',
                        label: const Text('A–Z'),
                        onSelected: (_) => ref
                            .read(exploreProvider.notifier)
                            .updateFilter(
                              explore.filter.copyWith(sortBy: 'name'),
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: ResponsiveContainer(
                padding: EdgeInsets.fromLTRB(
                  resp.horizontalPadding,
                  10,
                  resp.horizontalPadding,
                  2,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ActionChip(
                        avatar: const Icon(
                          Icons.local_offer_outlined,
                          size: 17,
                          color: AppColors.primary,
                        ),
                        label: const Text('Offers & Coupons'),
                        onPressed: () => context.push('/offers'),
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        avatar: const Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 17,
                          color: AppColors.primary,
                        ),
                        label: const Text('Wallet & Coins'),
                        onPressed: () => auth.isAuthenticated
                            ? context.push('/wallet')
                            : context.go('/login'),
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        avatar: const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 17,
                          color: AppColors.primary,
                        ),
                        label: const Text('Scan Session QR'),
                        onPressed: () => auth.isAuthenticated
                            ? context.push('/qr-scanner')
                            : context.go('/login'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (explore.featuredSalons.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  padding: EdgeInsets.fromLTRB(
                    resp.horizontalPadding,
                    14,
                    resp.horizontalPadding,
                    10,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: AppColors.secondary,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Open & Trending Now',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: resp.horizontalPadding,
                  ),
                  scrollDirection: Axis.horizontal,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0;
                            i < explore.featuredSalons.length;
                            i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          _FeaturedSalonCard(
                            salon: explore.featuredSalons[i],
                            onTap: () => context.push(
                              '/salon/${explore.featuredSalons[i].id}',
                              extra: explore.featuredSalons[i],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(
              child: ResponsiveContainer(
                padding: EdgeInsets.fromLTRB(
                  resp.horizontalPadding,
                  18,
                  resp.horizontalPadding,
                  10,
                ),
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'All Salons',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!explore.isLoading)
                      Text(
                        '(${explore.totalElements})',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                  ],
                ),
              ),
            ),
            if (explore.isLoading && explore.salons.isEmpty)
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  child: const ShimmerListPlaceholder(count: 4, height: 146),
                ),
              )
            else if (explore.error != null && explore.salons.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorStateView(
                  error: explore.error!,
                  onRetry: () => ref.read(exploreProvider.notifier).refresh(),
                ),
              )
            else if (explore.salons.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyStateView(
                  icon: Icons.store_mall_directory_outlined,
                  title: 'No Salons Match Your Filters',
                  subtitle:
                      'Try clearing city or rating filters, or verify your backend connection.',
                  actionLabel: 'Reset Filters',
                  onAction: () {
                    _searchCtrl.clear();
                    ref
                        .read(exploreProvider.notifier)
                        .updateFilter(const ExploreFilter());
                  },
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  resp.horizontalPadding,
                  4,
                  resp.horizontalPadding,
                  28,
                ),
                sliver: SliverList.separated(
                  itemCount: (explore.salons.length / cols).ceil(),
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, rowIndex) {
                    final start = rowIndex * cols;
                    final end = (start + cols).clamp(0, explore.salons.length);
                    if (cols == 1) {
                      final salon = explore.salons[start];
                      return StaggeredEntrance(
                        index: rowIndex,
                        child: _SalonCard(
                          salon: salon,
                          waitMinutes: explore.effectiveWaitMinutes(salon),
                          queueCount: explore.effectiveQueueCount(salon),
                          onTap: () =>
                              context.push('/salon/${salon.id}', extra: salon),
                        ),
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (int c = 0; c < cols; c++) ...[
                            if (c > 0) const SizedBox(width: 14),
                            if (start + c < end)
                              Expanded(
                                child: StaggeredEntrance(
                                  index: start + c,
                                  child: _SalonCard(
                                    salon: explore.salons[start + c],
                                    waitMinutes: explore.effectiveWaitMinutes(
                                      explore.salons[start + c],
                                    ),
                                    queueCount: explore.effectiveQueueCount(
                                      explore.salons[start + c],
                                    ),
                                    onTap: () => context.push(
                                      '/salon/${explore.salons[start + c].id}',
                                      extra: explore.salons[start + c],
                                    ),
                                  ),
                                ),
                              )
                            else
                              const Expanded(child: SizedBox.shrink()),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            if (explore.isLoadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedSalonCard extends StatelessWidget {
  const _FeaturedSalonCard({required this.salon, required this.onTap});

  final SalonModel salon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 236, maxWidth: 268),
      child: ScaleTapCard(
        haptic: true,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppColors.brandHeroGradient,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SalonAvatarImage(
                    name: salon.name,
                    imageUrl: salon.imageUrl,
                    size: 42,
                    borderRadius: 12,
                  ),
                  const Spacer(),
                  const StatusPill(
                    label: 'OPEN NOW',
                    color: AppColors.secondaryLight,
                    pulse: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                salon.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.star_rounded,
                      color: AppColors.secondaryLight, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    salon.rating.toStringAsFixed(1),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      salon.city ?? 'Nearby',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SalonCard extends StatelessWidget {
  const _SalonCard({
    required this.salon,
    required this.onTap,
    this.waitMinutes,
    this.queueCount,
  });

  final SalonModel salon;
  final VoidCallback onTap;
  final int? waitMinutes;
  final int? queueCount;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ScaleTapCard(
      haptic: true,
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Hero(
                    tag: 'salon-avatar-${salon.id}',
                    child: SalonAvatarImage(
                      name: salon.name,
                      imageUrl: salon.imageUrl,
                      size: 54,
                      borderRadius: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                salon.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusPill(
                              label: salon.isOpen ? 'OPEN' : 'CLOSED',
                              color: salon.isOpen
                                  ? AppColors.success
                                  : AppColors.error,
                              pulse: salon.isOpen,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          [salon.address, salon.city]
                              .where((s) => s != null && s.trim().isNotEmpty)
                              .join(', '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: AppColors.secondary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  salon.rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  ' (${salon.totalReviews})',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            if (salon.distanceKm != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.near_me_rounded,
                                    size: 13,
                                    color: cs.primary,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${salon.distanceKm!.toStringAsFixed(1)} km',
                                    style: TextStyle(
                                      color: cs.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            if (waitMinutes != null)
                              StatusPill(
                                label: waitMinutes == 0
                                    ? 'No Wait'
                                    : '~${waitMinutes}m wait',
                                color: waitMinutes == 0
                                    ? AppColors.success
                                    : AppColors.secondary,
                                icon: Icons.hourglass_bottom_rounded,
                              ),
                            if (queueCount != null && queueCount! > 0)
                              StatusPill(
                                label: '$queueCount in queue',
                                color: AppColors.info,
                              ),
                            if (salon.startingPrice != null)
                              Text(
                                'From ₹${salon.startingPrice!.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: AppColors.primary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Divider(height: 16),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 15,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      salon.distanceKm != null
                          ? '${salon.distanceKm!.toStringAsFixed(1)} km (~${salon.travelMinutes ?? SmartEtaService.estimateTravelMinutes(salon.distanceKm!)} min) • ${DateTimeUtils.formatTimeString(salon.openingTime)}'
                          : '${DateTimeUtils.formatTimeString(salon.openingTime)} – ${DateTimeUtils.formatTimeString(salon.closingTime)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.mintTint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'View Details →',
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
