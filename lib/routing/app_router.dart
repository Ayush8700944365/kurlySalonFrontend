import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/widgets/role_workspace_shell.dart';
import 'package:kurly_saloon/core/widgets/status_states.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/features/admin/admin_finance_screen.dart';
import 'package:kurly_saloon/features/admin/admin_offers_screen.dart';
import 'package:kurly_saloon/features/admin/admin_screens.dart';
import 'package:kurly_saloon/features/admin/admin_shell.dart';
import 'package:kurly_saloon/features/auth/auth_extra_screens.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:kurly_saloon/features/auth/forgot_password_screen.dart';
import 'package:kurly_saloon/features/auth/login_screen.dart';
import 'package:kurly_saloon/features/auth/register_screen.dart';
import 'package:kurly_saloon/features/barber/barber_bookings_screen.dart';
import 'package:kurly_saloon/features/barber/barber_home_screen.dart';
import 'package:kurly_saloon/features/barber/barber_shell.dart';
import 'package:kurly_saloon/features/common/static_info_screens.dart';
import 'package:kurly_saloon/features/customer/booking/live_queue_screen.dart';
import 'package:kurly_saloon/features/customer/booking/my_bookings_screen.dart';
import 'package:kurly_saloon/features/customer/customer_shell.dart';
import 'package:kurly_saloon/features/customer/explore/explore_screen.dart';
import 'package:kurly_saloon/features/customer/offers/offers_screen.dart';
import 'package:kurly_saloon/features/customer/profile/customer_profile_screen.dart';
import 'package:kurly_saloon/features/customer/qr/qr_scanner_screen.dart';
import 'package:kurly_saloon/features/customer/salon_detail/salon_detail_screen.dart';
import 'package:kurly_saloon/features/customer/salon_detail/salon_extra_views.dart';
import 'package:kurly_saloon/features/customer/wallet/wallet_coins_screen.dart';
import 'package:kurly_saloon/features/notifications/notifications_screen.dart';
import 'package:kurly_saloon/features/onboarding/splash_onboarding_screen.dart';
import 'package:kurly_saloon/features/onboarding/splash_screen.dart';
import 'package:kurly_saloon/features/owner/catalog/owner_catalog_screen.dart';
import 'package:kurly_saloon/features/owner/dashboard/owner_dashboard_screen.dart';
import 'package:kurly_saloon/features/owner/earnings/owner_earnings_screen.dart';
import 'package:kurly_saloon/features/owner/offers/owner_offers_screen.dart';
import 'package:kurly_saloon/features/owner/operations/owner_operations_screen.dart';
import 'package:kurly_saloon/features/owner/owner_shell.dart';
import 'package:kurly_saloon/features/owner/salons/owner_salons_screen.dart';
import 'package:kurly_saloon/features/owner/salons/salon_approval_screen.dart';

bool _isSharedUtilityRoute(String loc) =>
    loc == '/notifications' ||
    loc == '/settings' ||
    loc == '/privacy-policy' ||
    loc == '/terms' ||
    loc == '/help-support' ||
    loc == '/verify-account' ||
    loc == '/action-result' ||
    loc == '/session-expired' ||
    loc == '/unauthorized' ||
    loc == '/maintenance' ||
    loc.startsWith('/error/');

bool _isUnauthenticatedAllowedRoute(String loc) =>
    loc == '/login' ||
    loc == '/register' ||
    loc == '/forgot-password' ||
    loc == '/otp-verify' ||
    loc == '/reset-password' ||
    _isSharedUtilityRoute(loc);

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  final flavor = ref.watch(appFlavorProvider);

  String homeForRole(UserRole? role) {
    return switch (role) {
      UserRole.salonOwner => '/owner/dashboard',
      UserRole.barber => '/barber/home',
      UserRole.admin => '/admin/dashboard',
      UserRole.customer || null =>
        flavor.allowsGuestExplore ? '/explore' : '/login',
    };
  }

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final config = ref.read(appConfigProvider);
      final loc = state.matchedLocation;

      if (auth.status == AuthStatus.initializing) {
        return loc == '/splash' ? null : '/splash';
      }

      if (!auth.isAuthenticated) {
        if (flavor.isAdminApp && loc == '/register') {
          return '/login';
        }
        if (!flavor.allowsGuestExplore) {
          return _isUnauthenticatedAllowedRoute(loc) ? null : '/login';
        }
        if (loc == '/splash') {
          if (!config.hasSeenOnboarding) return '/onboarding';
          return '/explore';
        }
        final isStaffRoute = loc.startsWith('/owner') ||
            loc.startsWith('/barber') ||
            loc.startsWith('/admin') ||
            loc == '/notifications' ||
            loc == '/wallet' ||
            loc == '/qr-scanner' ||
            loc == '/verify-account';
        if (isStaffRoute) return '/login';
        return null;
      }

      final targetHome = homeForRole(auth.role);
      if (loc == '/splash' ||
          loc == '/onboarding' ||
          loc == '/login' ||
          loc == '/register' ||
          loc == '/forgot-password' ||
          loc == '/otp-verify' ||
          loc == '/reset-password') {
        return targetHome;
      }

      // Enforce both flavor isolation and role isolation
      if (flavor.isCustomerApp &&
          (loc.startsWith('/owner') ||
              loc.startsWith('/barber') ||
              loc.startsWith('/admin'))) {
        return '/explore';
      }
      if (flavor.isPartnerApp &&
          !loc.startsWith('/owner') &&
          !loc.startsWith('/barber') &&
          !_isSharedUtilityRoute(loc)) {
        return targetHome;
      }
      if (flavor.isAdminApp &&
          !loc.startsWith('/admin') &&
          !_isSharedUtilityRoute(loc)) {
        return '/admin/dashboard';
      }

      // Keep each role cleanly inside its designated workspace
      if (auth.role == UserRole.salonOwner &&
          !loc.startsWith('/owner') &&
          !_isSharedUtilityRoute(loc)) {
        return '/owner/dashboard';
      }
      if (auth.role == UserRole.barber &&
          !loc.startsWith('/barber') &&
          !_isSharedUtilityRoute(loc)) {
        return '/barber/home';
      }
      if (auth.role == UserRole.admin &&
          !loc.startsWith('/admin') &&
          !_isSharedUtilityRoute(loc)) {
        return '/admin/dashboard';
      }
      if (auth.role == UserRole.customer &&
          (loc.startsWith('/owner') ||
              loc.startsWith('/barber') ||
              loc.startsWith('/admin'))) {
        return '/explore';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/otp-verify',
        builder: (context, state) => OtpVerificationScreen(
          initialEmail: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) {
          final map = state.extra is Map
              ? Map<String, dynamic>.from(state.extra as Map)
              : const <String, dynamic>{};
          return ResetPasswordScreen(
            initialEmail: (map['email'] ?? '').toString(),
            initialOtp: (map['otp'] ?? '').toString(),
          );
        },
      ),
      GoRoute(
        path: '/verify-account',
        builder: (_, _) => const AccountVerificationScreen(),
      ),
      GoRoute(
        path: '/action-result',
        builder: (context, state) => ActionResultScreen(
          args: state.extra is ActionResultArgs
              ? state.extra as ActionResultArgs
              : const ActionResultArgs(
                  isSuccess: true,
                  title: 'Completed',
                  message: 'Your action was completed.',
                  primaryRoute: '/explore',
                ),
        ),
      ),
      GoRoute(
        path: '/session-expired',
        builder: (context, _) => SystemStatusScreen(
          icon: Icons.lock_clock_rounded,
          title: 'Session Expired',
          message:
              'Your login session expired for security. Please sign in again to continue.',
          accentColor: AppColors.warning,
          primaryLabel: 'Sign In Again',
          onPrimary: () => context.go('/login'),
        ),
      ),
      GoRoute(
        path: '/unauthorized',
        builder: (context, _) => SystemStatusScreen(
          icon: Icons.gpp_maybe_outlined,
          title: 'Unauthorized Access',
          message:
              'Your current account role does not have permission to view that section.',
          accentColor: AppColors.error,
          primaryLabel: 'Return Home',
          onPrimary: () => context.go('/explore'),
        ),
      ),
      GoRoute(
        path: '/maintenance',
        builder: (context, _) => SystemStatusScreen(
          icon: Icons.engineering_outlined,
          title: 'Scheduled Maintenance',
          message:
              'KurlySaloon servers are upgrading right now. Please try again in a few minutes.',
          accentColor: AppColors.info,
          primaryLabel: 'Retry Connection',
          onPrimary: () => context.go('/explore'),
          showServerConfig: true,
        ),
      ),
      GoRoute(
        path: '/error/network',
        builder: (context, _) => SystemStatusScreen(
          icon: Icons.wifi_off_rounded,
          title: 'No Internet Connection',
          message:
              'Verify Wi-Fi or mobile data connectivity, or configure a local backend endpoint.',
          accentColor: AppColors.warning,
          primaryLabel: 'Retry',
          onPrimary: () => context.go('/explore'),
          showServerConfig: true,
        ),
      ),
      GoRoute(
        path: '/error/server',
        builder: (context, _) => SystemStatusScreen(
          icon: Icons.cloud_off_rounded,
          title: 'Server Unavailable',
          message:
              'Could not reach your Spring Boot backend server. Check that it is running or update your server URL.',
          accentColor: AppColors.error,
          primaryLabel: 'Retry',
          onPrimary: () => context.go('/explore'),
          showServerConfig: true,
        ),
      ),
      GoRoute(
        path: '/error/general',
        builder: (context, _) => SystemStatusScreen(
          icon: Icons.error_outline_rounded,
          title: 'Unexpected Error',
          message: 'An unexpected issue occurred while loading this view.',
          accentColor: AppColors.error,
          primaryLabel: 'Go Home',
          onPrimary: () => context.go('/explore'),
          showServerConfig: true,
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/privacy-policy',
        builder: (_, _) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: '/terms',
        builder: (_, _) => const TermsConditionsScreen(),
      ),
      GoRoute(
        path: '/help-support',
        builder: (_, _) => const HelpSupportScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/qr-scanner',
        builder: (context, state) => QrScannerScreen(
          expectedBooking:
              state.extra is BookingModel ? state.extra as BookingModel : null,
        ),
      ),
      GoRoute(
        path: '/wallet',
        builder: (_, _) => const WalletCoinsScreen(),
      ),
      GoRoute(
        path: '/offers',
        builder: (context, state) {
          final map = state.extra is Map
              ? Map<String, dynamic>.from(state.extra as Map)
              : const <String, dynamic>{};
          return OffersScreen(
            salonId: map['salonId']?.toString(),
            salonName: map['salonName']?.toString(),
          );
        },
      ),
      GoRoute(
        path: '/salon/:id',
        builder: (context, state) => SalonDetailScreen(
          salonId: state.pathParameters['id'] ?? '',
          initialSalon: state.extra is SalonModel ? state.extra as SalonModel : null,
        ),
      ),
      GoRoute(
        path: '/salon/:id/branch',
        builder: (context, state) {
          final map = state.extra is Map
              ? Map<String, dynamic>.from(state.extra as Map)
              : const <String, dynamic>{};
          return BranchDetailsScreen(
            branch: map['branch'] as BranchModel,
            salonName: map['salonName']?.toString(),
          );
        },
      ),
      GoRoute(
        path: '/salon/:id/barber',
        builder: (context, state) {
          final map = state.extra is Map
              ? Map<String, dynamic>.from(state.extra as Map)
              : const <String, dynamic>{};
          return BarberProfileScreen(
            barber: map['barber'] as BarberModel,
            salonId:
                map['salonId']?.toString() ?? state.pathParameters['id'],
          );
        },
      ),
      GoRoute(
        path: '/owner/offers',
        builder: (_, _) => const OwnerOffersScreen(),
      ),
      GoRoute(
        path: '/owner/earnings',
        builder: (_, _) => const OwnerEarningsScreen(),
      ),
      GoRoute(
        path: '/owner/salon-approval',
        builder: (context, state) => SalonApprovalStatusScreen(
          salon: state.extra as SalonModel,
        ),
      ),
      GoRoute(
        path: '/queue/:bookingId',
        builder: (context, state) => LiveQueueScreen(
          bookingId: state.pathParameters['bookingId'],
        ),
      ),
      // Customer Shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            CustomerShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (_, _) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/bookings',
                builder: (_, _) => const MyBookingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/queue',
                builder: (_, _) => const LiveQueueScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const CustomerProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      // Salon Owner Shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => OwnerShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/owner/dashboard',
                builder: (_, _) => const OwnerDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/owner/desk',
                builder: (_, _) => const OwnerOperationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/owner/catalog',
                builder: (_, _) => const OwnerCatalogScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/owner/salons',
                builder: (_, _) => const OwnerSalonsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/owner/account',
                builder: (_, _) =>
                    const StaffAccountScreen(title: 'Owner Account'),
              ),
            ],
          ),
        ],
      ),
      // Barber Shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => BarberShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/barber/home',
                builder: (_, _) => const BarberHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/barber/history',
                builder: (_, _) => const BarberBookingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/barber/account',
                builder: (_, _) =>
                    const StaffAccountScreen(title: 'Barber Account'),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/admin/account',
        builder: (_, _) => const StaffAccountScreen(title: 'Admin Account'),
      ),
      // Admin Shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AdminShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/dashboard',
                builder: (_, _) => const AdminPlatformScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/salons',
                builder: (_, _) => const AdminSalonsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/offers',
                builder: (_, _) => const AdminOffersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/finance',
                builder: (_, state) => AdminFinanceScreen(
                  initialCustomerId: state.uri.queryParameters['customerId'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/users',
                builder: (_, _) => const AdminUsersScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
