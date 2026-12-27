import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_tokens.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flavor = ref.watch(appFlavorProvider);
    final isPartner = flavor.isPartnerApp;
    final isAdmin = flavor.isAdminApp;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.brandHeroGradient),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.78, end: 1.0),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutBack,
                    builder: (context, value, child) => Opacity(
                      opacity: value.clamp(0.0, 1.0),
                      child: Transform.scale(scale: value, child: child),
                    ),
                    child: Container(
                      width: 132,
                      height: 132,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(
                          color: AppColors.secondaryLight.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 32,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'assets/images/kurly_logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(
                            isAdmin
                                ? Icons.admin_panel_settings_rounded
                                : (isPartner
                                    ? Icons.storefront_rounded
                                    : Icons.content_cut_rounded),
                            size: 48,
                            color: AppColors.secondaryLight,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TweenAnimationBuilder<Offset>(
                    tween: Tween(
                      begin: const Offset(0, 0.28),
                      end: Offset.zero,
                    ),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (context, offset, child) =>
                        FractionalTranslation(translation: offset, child: child),
                    child: Column(
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryLight
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isAdmin
                                        ? Icons.admin_panel_settings_rounded
                                        : (isPartner
                                            ? Icons.storefront_rounded
                                            : Icons.content_cut_rounded),
                                    size: 13,
                                    color: AppColors.secondaryLight,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    isAdmin
                                        ? 'ADMIN WEB PORTAL'
                                        : (isPartner
                                            ? 'PARTNER STUDIO'
                                            : 'SALON BOOKING APP'),
                                    style: const TextStyle(
                                      color: AppColors.secondaryLight,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          flavor.appTitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isAdmin
                              ? 'Platform Moderation, Global Offers, Wallets & Live Telemetry'
                              : (isPartner
                                  ? 'Salon Operations, Barber Chair & Queue Studio'
                                  : 'Smart Salon Discovery, Live Queues & QR Check-In'),
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: AppColors.secondaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
