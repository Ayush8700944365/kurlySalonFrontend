import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/responsive.dart';
import 'package:kurly_saloon/core/widgets/animated_widgets.dart';
import 'package:kurly_saloon/core/widgets/server_config_sheet.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _page = 0;
  bool _pillConfirmed = false;

  static const _customerSlides = [
    _SlideData(
      icon: Icons.location_searching_rounded,
      badge: 'NEARBY SALONS',
      pillLabel: 'Nearby • 4m walk',
      morphedPillLabel: 'Sorted by Wait Time',
      title: 'Meet your\nnext barber.',
      subtitle:
          'Browse nearby salons ordered by live queue wait time, transparent branch prices, and travel ETA.',
      accent: AppColors.secondary,
    ),
    _SlideData(
      icon: Icons.schedule_rounded,
      badge: 'ZERO-WAIT SLOTS',
      pillLabel: '4:00 PM Slot',
      morphedPillLabel: '4:30 PM Confirmed',
      title: 'Your chair,\nyour time.',
      subtitle:
          'Book 15-minute slots or join a live walk-in queue with Leave-Now distance alerts and instant QR check-in.',
      accent: AppColors.primaryLight,
    ),
    _SlideData(
      icon: Icons.favorite_rounded,
      badge: 'WALLET & REWARDS',
      pillLabel: 'Save Offer',
      morphedPillLabel: 'Saved to Wallet',
      title: 'Your cut,\non repeat.',
      subtitle:
          'Apply exclusive salon offers, redeem KurlySaloon Coins, track live chair progress, and rebook in a tap.',
      accent: AppColors.warmAccent,
    ),
  ];

  static const _partnerSlides = [
    _SlideData(
      icon: Icons.storefront_rounded,
      badge: 'SALON OPERATIONS',
      pillLabel: 'Chair #1 Live',
      morphedPillLabel: '3 Stylists Active',
      title: 'Own your\nsalon floor.',
      subtitle:
          'Manage multi-branch catalogs, barber rosters, working hours, and real-time queue health cleanly.',
      accent: AppColors.secondary,
    ),
    _SlideData(
      icon: Icons.directions_walk_rounded,
      badge: '3-FIELD WALK-IN DESK',
      pillLabel: 'Walk-In Ready',
      morphedPillLabel: 'Added to Queue',
      title: 'Speed up\nevery walk-in.',
      subtitle:
          'Enter Name, Phone, and Service in seconds with automatic barber assignment and live ticket tracking.',
      accent: AppColors.primaryLight,
    ),
    _SlideData(
      icon: Icons.qr_code_2_rounded,
      badge: 'QR SESSION CONTROL',
      pillLabel: 'Dynamic QR',
      morphedPillLabel: 'Verified Chair',
      title: 'Live queues,\nzero chaos.',
      subtitle:
          'Generate single-use session QRs for customers, stream cut progress, and unlock wallet payouts.',
      accent: AppColors.warmAccent,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _exploreAsGuest() async {
    await ref.read(appConfigProvider.notifier).markOnboardingSeen();
    ref.read(authProvider.notifier).enterGuestMode();
    if (mounted) context.go('/explore');
  }

  Future<void> _goLogin() async {
    await ref.read(appConfigProvider.notifier).markOnboardingSeen();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final resp = Responsive.of(context);
    final flavor = ref.watch(appFlavorProvider);
    final slides = flavor.isPartnerApp ? _partnerSlides : _customerSlides;
    final activeSlide = slides[_page];

    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 1120,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.asset(
                                'assets/images/kurly_logo.png',
                                width: 22,
                                height: 22,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  flavor.isPartnerApp
                                      ? Icons.storefront_rounded
                                      : Icons.content_cut_rounded,
                                  color: AppColors.secondaryLight,
                                  size: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                flavor.appTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Server Settings',
                    onPressed: () => showServerConfigSheet(context),
                    icon: const Icon(
                      Icons.dns_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  if (flavor.allowsGuestExplore)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        side: const BorderSide(color: AppColors.lightOutline),
                      ),
                      onPressed: _exploreAsGuest,
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          color: AppColors.lightTextPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() {
                    _page = i;
                    _pillConfirmed = false;
                  }),
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 720;
                        final tightHeight = constraints.maxHeight < 420;
                        final cardWidget = _OnboardingHeroCard(
                          slide: slide,
                          compact: tightHeight || resp.isCompact,
                          confirmed: _pillConfirmed,
                          onTogglePill: () =>
                              setState(() => _pillConfirmed = !_pillConfirmed),
                        );
                        final copyWidget = _OnboardingCopyBlock(
                          slide: slide,
                          compact: tightHeight || resp.isCompact,
                        );

                        if (isWide) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Center(child: cardWidget),
                                ),
                                const SizedBox(width: 40),
                                Expanded(
                                  flex: 5,
                                  child: SingleChildScrollView(
                                    child: copyWidget,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              cardWidget,
                              SizedBox(height: tightHeight ? 14 : 22),
                              copyWidget,
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              SmoothPageIndicator(
                controller: _pageController,
                count: slides.length,
                effect: const ExpandingDotsEffect(
                  activeDotColor: AppColors.primary,
                  dotColor: AppColors.lightOutline,
                  dotHeight: 8,
                  dotWidth: 10,
                  expansionFactor: 3.4,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (flavor.allowsGuestExplore) ...[
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          side: const BorderSide(color: AppColors.lightOutline),
                        ),
                        onPressed: _exploreAsGuest,
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Explore Salons'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () {
                        if (_page < slides.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 340),
                            curve: Curves.easeOutCubic,
                          );
                        } else {
                          _goLogin();
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _page < slides.length - 1
                                ? 'Next'
                                : (activeSlide.badge.isNotEmpty
                                    ? 'Get started'
                                    : 'Sign In'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingHeroCard extends StatelessWidget {
  const _OnboardingHeroCard({
    required this.slide,
    required this.compact,
    required this.confirmed,
    required this.onTogglePill,
  });

  final _SlideData slide;
  final bool compact;
  final bool confirmed;
  final VoidCallback onTogglePill;

  @override
  Widget build(BuildContext context) {
    final cardHeight = compact ? 204.0 : 280.0;
    final cardWidth = compact ? 258.0 : 310.0;

    return StaggeredEntrance(
      duration: const Duration(milliseconds: 360),
      child: Center(
        child: SizedBox(
          width: cardWidth + 14,
          height: cardHeight + 14,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Rotated editorial card behind foreground hero card (matches video stack)
              Transform.rotate(
                angle: -0.045,
                child: Container(
                  width: cardWidth - 10,
                  height: cardHeight - 6,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ),
              Container(
                width: cardWidth,
                height: cardHeight,
                padding: EdgeInsets.all(compact ? 16 : 20),
                decoration: BoxDecoration(
                  gradient: AppColors.brandHeroGradient,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.22),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: onTogglePill,
                      borderRadius: BorderRadius.circular(999),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: confirmed
                              ? AppColors.secondaryLight
                              : Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              confirmed
                                  ? Icons.check_circle_rounded
                                  : Icons.schedule_rounded,
                              size: 14,
                              color: confirmed
                                  ? AppColors.primaryDark
                                  : AppColors.secondaryLight,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                confirmed
                                    ? slide.morphedPillLabel
                                    : slide.pillLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: confirmed
                                      ? AppColors.primaryDark
                                      : Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    Center(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.88, end: 1.0),
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutBack,
                        builder: (context, scale, child) =>
                            Transform.scale(scale: scale, child: child),
                        child: Container(
                          width: compact ? 84 : 108,
                          height: compact ? 84 : 108,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.12),
                            border: Border.all(
                              color: AppColors.secondaryLight
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                          child: Icon(
                            slide.icon,
                            size: compact ? 42 : 52,
                            color: AppColors.secondaryLight,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        slide.badge,
                        style: const TextStyle(
                          color: AppColors.secondaryLight,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Overlapping circular emblem badge (video frame seam)
              Positioned(
                right: 2,
                bottom: 2,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.lightOutline,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: slide.accent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.content_cut_rounded,
                        color: Colors.white,
                        size: 20,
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

class _OnboardingCopyBlock extends StatelessWidget {
  const _OnboardingCopyBlock({
    required this.slide,
    required this.compact,
  });

  final _SlideData slide;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          slide.title,
          style: (compact
                  ? Theme.of(context).textTheme.headlineMedium
                  : Theme.of(context).textTheme.headlineLarge)
              ?.copyWith(
            color: AppColors.lightTextPrimary,
            fontWeight: FontWeight.w900,
            height: 1.08,
            letterSpacing: -0.9,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          slide.subtitle,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.lightTextSecondary,
                height: 1.45,
              ),
        ),
      ],
    );
  }
}

class _SlideData {
  const _SlideData({
    required this.icon,
    required this.badge,
    required this.pillLabel,
    required this.morphedPillLabel,
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  final IconData icon;
  final String badge;
  final String pillLabel;
  final String morphedPillLabel;
  final String title;
  final String subtitle;
  final Color accent;
}
