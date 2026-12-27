import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/storage/token_storage.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/theme/app_theme.dart';
import 'package:kurly_saloon/core/widgets/server_config_sheet.dart';
import 'package:kurly_saloon/core/widgets/status_states.dart';
import 'package:kurly_saloon/data/repositories/admin_repository.dart';
import 'package:kurly_saloon/data/repositories/auth_repository.dart';
import 'package:kurly_saloon/data/repositories/notification_repository.dart';
import 'package:kurly_saloon/data/repositories/payment_review_repository.dart';
import 'package:kurly_saloon/data/repositories/public_repository.dart';
import 'package:kurly_saloon/data/repositories/wallet_offers_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/features/admin/admin_finance_screen.dart';
import 'package:kurly_saloon/features/admin/admin_offers_screen.dart';
import 'package:kurly_saloon/features/admin/admin_screens.dart';
import 'package:kurly_saloon/features/auth/auth_extra_screens.dart';
import 'package:kurly_saloon/features/auth/login_screen.dart';
import 'package:kurly_saloon/features/common/static_info_screens.dart';
import 'package:kurly_saloon/features/customer/explore/explore_screen.dart';
import 'package:kurly_saloon/features/customer/offers/offers_screen.dart';
import 'package:kurly_saloon/features/customer/salon_detail/salon_extra_views.dart';
import 'package:kurly_saloon/features/customer/wallet/wallet_coins_screen.dart';
import 'package:kurly_saloon/features/onboarding/splash_onboarding_screen.dart';
import 'package:kurly_saloon/features/onboarding/splash_screen.dart';
import 'package:kurly_saloon/features/owner/salons/salon_approval_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemTokenStorage extends TokenStorage {
  AuthSession? _session;

  _MemTokenStorage();

  @override
  Future<AuthSession?> readSession() async => _session;

  @override
  Future<void> saveSession(AuthSession session) async {
    _session = session;
  }

  @override
  Future<void> clearSession() async {
    _session = null;
  }
}

class _StubHttpAdapter implements HttpClientAdapter {
  _StubHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _json(Object data, int code) => ResponseBody.fromString(
      jsonEncode(data),
      code,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

class _FakePublicRepository extends PublicRepository {
  _FakePublicRepository(super.client);

  static const _sampleSalons = [
    SalonModel(
      id: 's1',
      name: 'Emerald Signature Grooming Studio & Luxury Hair Lounge',
      description: 'Precision fades, botanical scalp rituals, and express queues.',
      city: 'Bengaluru',
      state: 'Karnataka',
      openingTime: '09:00',
      closingTime: '21:30',
      isOpen: true,
      rating: 4.9,
      totalReviews: 128,
      distanceKm: 1.8,
    ),
    SalonModel(
      id: 's2',
      name: 'Mint Leaf Unisex Salon',
      city: 'Mumbai',
      openingTime: '10:00',
      closingTime: '20:00',
      isOpen: false,
      rating: 4.6,
      totalReviews: 54,
      distanceKm: 3.4,
    ),
  ];

  @override
  Future<List<SalonModel>> getPublicSalons({
    String? city,
    bool? isOpen,
    String status = 'APPROVED',
  }) async =>
      _sampleSalons.where((s) => isOpen == null || s.isOpen == isOpen).toList();

  @override
  Future<PagedResponse<SalonModel>> searchSalons({
    String? query,
    String? city,
    bool? isOpen,
    String status = 'APPROVED',
    double? minRating,
    double? lat,
    double? lng,
    double? radiusKm,
    String? sortBy,
    int page = 0,
    int size = 20,
  }) async =>
      const PagedResponse<SalonModel>(
        content: _sampleSalons,
        page: 0,
        size: 20,
        totalElements: 2,
        totalPages: 1,
        hasNext: false,
        hasPrevious: false,
      );
}

Future<Widget> _wrapScreen({
  required Widget child,
  required SharedPreferences prefs,
  double textScale = 1.0,
  AppFlavor flavor = AppFlavor.customer,
  List<Override> extraOverrides = const [],
}) async {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
      appFlavorProvider.overrideWithValue(flavor),
      ...extraOverrides,
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: inner!,
      ),
      home: child,
    ),
  );
}

void main() {
  group('Responsive UI & New Screens Suite', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    testWidgets(
      'ExploreScreen renders with 0 RenderFlex overflows on compact phone, landscape, tablet & 1.4x scale',
      (tester) async {
        final apiClient = ApiClient(
          baseUrl: 'http://127.0.0.1:8080',
          tokenStorage: _MemTokenStorage(),
          onSessionExpired: () {},
        );
        final fakeRepo = _FakePublicRepository(apiClient);

        final viewports = [
          (size: const Size(320, 568), scale: 1.0, label: 'Compact 320px'),
          (size: const Size(390, 844), scale: 1.4, label: 'Standard 1.4x font'),
          (size: const Size(844, 390), scale: 1.0, label: 'Landscape 844x390'),
          (size: const Size(900, 1200), scale: 1.2, label: 'Tablet 900x1200'),
          (size: const Size(1600, 900), scale: 1.0, label: 'iMac Wide 1600x900'),
        ];

        for (final vp in viewports) {
          tester.view.physicalSize = vp.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final errors = <FlutterErrorDetails>[];
          final prevOnError = FlutterError.onError;
          FlutterError.onError = (d) => errors.add(d);
          try {
            await tester.pumpWidget(
              await _wrapScreen(
                prefs: prefs,
                textScale: vp.scale,
                extraOverrides: [
                  publicRepositoryProvider.overrideWithValue(fakeRepo),
                ],
                child: ExploreScreen(key: ValueKey(vp.label)),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
            expect(find.text('Offers & Coupons'), findsOneWidget);
            expect(find.text('Fastest Queue'), findsOneWidget);

            await tester.drag(find.byType(CustomScrollView), const Offset(0, -480));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));

            expect(
              errors.where((e) => e.toString().contains('overflowed')),
              isEmpty,
              reason: 'Overflow detected at ${vp.label}: $errors',
            );
            expect(find.text('View Details →'), findsWidgets);
          } finally {
            FlutterError.onError = prevOnError;
          }
        }
      },
    );

    testWidgets(
      'OnboardingScreen renders cleanly on compact phone, landscape & iMac wide without overflow',
      (tester) async {
        for (final size in const [
          Size(320, 568),
          Size(844, 390),
          Size(1440, 900),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            await _wrapScreen(
              prefs: prefs,
              child: const OnboardingScreen(),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('KurlySaloon'), findsWidgets);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Splash, Settings, Legal, Branch, Barber, Approval, Result, and SystemStatus screens render cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        const branch = BranchModel(
          id: 'b1',
          salonId: 's1',
          branchName: 'Indiranagar Lounge',
          address: '100 Feet Road',
          city: 'Bengaluru',
          state: 'Karnataka',
          pincode: '560038',
          openingTime: '09:00',
          closingTime: '21:00',
          isOpen: true,
        );
        const barber = BarberModel(
          barberProfileId: 'bp1',
          name: 'Aarav Rao',
          experienceYears: 6,
          specializations: ['Skin Fade', 'Beard Sculpt'],
          bio: 'Master barber specializing in precision scissor cuts.',
          liveStatus: BarberLiveStatusValue.available,
        );
        const salon = SalonModel(
          id: 's1',
          name: 'Emerald Cuts',
          city: 'Bengaluru',
          state: 'Karnataka',
          latitude: 12.9716,
          longitude: 77.5946,
          status: SalonStatus.approved,
        );

        final widgets = [
          const SplashScreen(),
          const SettingsScreen(),
          const PrivacyPolicyScreen(),
          const TermsConditionsScreen(),
          const HelpSupportScreen(),
          const BranchDetailsScreen(branch: branch, salonName: 'Emerald Cuts'),
          const BarberProfileScreen(barber: barber, salonId: 's1'),
          const SalonApprovalStatusScreen(salon: salon),
          const ActionResultScreen(
            args: ActionResultArgs(
              isSuccess: true,
              title: 'Password Updated',
              message: 'Your credentials were updated cleanly.',
              primaryRoute: '/login',
            ),
          ),
          const SystemStatusScreen(
            icon: Icons.lock_clock_rounded,
            title: 'Session Expired',
            message: 'Please sign in again.',
            accentColor: AppColors.warning,
            showServerConfig: true,
          ),
        ];

        for (final w in widgets) {
          await tester.pumpWidget(await _wrapScreen(prefs: prefs, child: w));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(tester.takeException(), isNull, reason: 'Failed on $w');
        }
      },
    );

    testWidgets(
      'WalletCoinsScreen displays Sec 14-15 synced balance and coins cleanly',
      (tester) async {
        final client = ApiClient(
          baseUrl: 'http://127.0.0.1:8080',
          tokenStorage: _MemTokenStorage(),
          onSessionExpired: () {},
        );
        client.dio.httpClientAdapter = _StubHttpAdapter((opts) async {
          if (opts.path == '/api/wallet') {
            return _json({'balance': 750, 'coinBalance': 120}, 200);
          }
          if (opts.path == '/api/coins/balance') {
            return _json({
              'coinBalance': 120,
              'earnedCoins': 200,
              'redeemedCoins': 80,
              'coinRedemptionRate': 0.5,
            }, 200);
          }
          if (opts.path == '/api/wallet/transactions' ||
              opts.path == '/api/coins/transactions' ||
              opts.path == '/api/payments/my') {
            return _json([], 200);
          }
          return _json({}, 404);
        });

        await tester.pumpWidget(
          await _wrapScreen(
            prefs: prefs,
            extraOverrides: [
              walletOffersRepositoryProvider
                  .overrideWithValue(WalletOffersRepository(client)),
              paymentReviewRepositoryProvider
                  .overrideWithValue(PaymentReviewRepository(client)),
            ],
            child: const WalletCoinsScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Synced'), findsOneWidget);
        expect(find.text('₹750'), findsOneWidget);

        await tester.tap(find.text('Coins'));
        await tester.pumpAndSettle();
        expect(find.text('120'), findsOneWidget);
        expect(find.text('1 coin = ₹0.50'), findsOneWidget);
      },
    );

    testWidgets(
      'WalletCoinsScreen handles 404 wallet API gracefully while showing real Payments tab',
      (tester) async {
        final client = ApiClient(
          baseUrl: 'http://127.0.0.1:8080',
          tokenStorage: _MemTokenStorage(),
          onSessionExpired: () {},
        );
        client.dio.httpClientAdapter = _StubHttpAdapter((opts) async {
          if (opts.path.startsWith('/api/wallet') ||
              opts.path.startsWith('/api/coins')) {
            return _json({'status': 404, 'message': 'Not found'}, 404);
          }
          if (opts.path == '/api/payments/my') {
            return _json([
              {
                'id': 'p1',
                'bookingId': 'bk1',
                'bookingReference': 'KS-9001',
                'amount': 499,
                'paymentMethod': 'UPI',
                'status': 'PAID',
              },
            ], 200);
          }
          return _json({}, 404);
        });

        await tester.pumpWidget(
          await _wrapScreen(
            prefs: prefs,
            extraOverrides: [
              walletOffersRepositoryProvider
                  .overrideWithValue(WalletOffersRepository(client)),
              paymentReviewRepositoryProvider
                  .overrideWithValue(PaymentReviewRepository(client)),
            ],
            child: const WalletCoinsScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Server Pending'), findsOneWidget);

        await tester.tap(find.text('Payments'));
        await tester.pumpAndSettle();
        expect(find.text('KS-9001'), findsOneWidget);
        expect(find.text('₹499'), findsOneWidget);
      },
    );

    testWidgets(
      'OffersScreen renders server offers and falls back cleanly on 404',
      (tester) async {
        final client200 = ApiClient(
          baseUrl: 'http://127.0.0.1:8080',
          tokenStorage: _MemTokenStorage(),
          onSessionExpired: () {},
        );
        client200.dio.httpClientAdapter = _StubHttpAdapter((opts) async {
          return _json([
            {
              'id': 'o1',
              'title': 'Emerald Welcome Offer',
              'description': 'Flat 20% off first booking',
              'couponCode': 'WELCOME20',
              'discountPercentage': 20,
              'category': 'NEW_CUSTOMER',
              'isActive': true,
            },
          ], 200);
        });

        await tester.pumpWidget(
          await _wrapScreen(
            prefs: prefs,
            extraOverrides: [
              walletOffersRepositoryProvider
                  .overrideWithValue(WalletOffersRepository(client200)),
            ],
            child: const OffersScreen(key: ValueKey('offers-200')),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Emerald Welcome Offer'), findsOneWidget);
        expect(find.text('WELCOME20'), findsOneWidget);

        final client404 = ApiClient(
          baseUrl: 'http://127.0.0.1:8080',
          tokenStorage: _MemTokenStorage(),
          onSessionExpired: () {},
        );
        client404.dio.httpClientAdapter = _StubHttpAdapter(
          (opts) async => _json({'status': 404}, 404),
        );
        await tester.pumpWidget(
          await _wrapScreen(
            prefs: prefs,
            extraOverrides: [
              walletOffersRepositoryProvider
                  .overrideWithValue(WalletOffersRepository(client404)),
            ],
            child: const OffersScreen(key: ValueKey('offers-404')),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Offers Service Endpoint Pending'), findsOneWidget);
      },
    );

    testWidgets(
      'ResetPasswordScreen validates password mismatch cleanly',
      (tester) async {
        await tester.pumpWidget(
          await _wrapScreen(
            prefs: prefs,
            child: const ResetPasswordScreen(
              initialEmail: 'riya@example.com',
              initialOtp: '123456',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(2), 'StrongPass1');
        await tester.enterText(fields.at(3), 'DifferentPass2');
        await tester.tap(find.text('Update Password'));
        await tester.pump();
        expect(find.text('Passwords do not match'), findsOneWidget);
      },
    );

    testWidgets(
      'ServerConfigSheet scrolls cleanly without overflow when keyboard and error box are visible',
      (tester) async {
        tester.view.physicalSize = const Size(390, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final client = ApiClient(
          baseUrl: 'http://10.0.2.2:8080',
          tokenStorage: _MemTokenStorage(),
          onSessionExpired: () {},
        );
        client.dio.httpClientAdapter = _StubHttpAdapter(
          (opts) async => _json({'status': 503, 'message': 'Offline'}, 503),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              tokenStorageProvider.overrideWithValue(_MemTokenStorage()),
              appFlavorProvider.overrideWithValue(AppFlavor.partner),
              authRepositoryProvider.overrideWithValue(
                AuthRepository(client),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                body: Builder(
                  builder: (ctx) => MediaQuery(
                    data: MediaQuery.of(ctx).copyWith(
                      viewInsets: const EdgeInsets.only(bottom: 340),
                    ),
                    child: Center(
                      child: ElevatedButton(
                        onPressed: () => showServerConfigSheet(ctx),
                        child: const Text('Open Config'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Config'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save & Test'));
        await tester.pumpAndSettle();

        expect(find.text('Backend Server Configuration'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Separate Admin Web Portal screens render cleanly on compact mobile (320px) and wide desktop (1600px) without overflow',
      (tester) async {
        final client = ApiClient(
          baseUrl: 'http://localhost:8080',
          tokenStorage: _MemTokenStorage(),
          onSessionExpired: () {},
        );
        client.dio.httpClientAdapter = _StubHttpAdapter((opts) async {
          if (opts.path == '/api/health') {
            return _json({'status': 'UP', 'database': 'UP'}, 200);
          }
          if (opts.path == '/actuator/health') {
            return _json({'status': 'UP'}, 200);
          }
          if (opts.path == '/actuator/metrics') {
            return _json({'names': ['process.uptime']}, 200);
          }
          if (opts.path == '/actuator/metrics/process.uptime') {
            return _json({
              'name': 'process.uptime',
              'baseUnit': 'seconds',
              'measurements': [
                {'statistic': 'VALUE', 'value': 42.0},
              ],
            }, 200);
          }
          if (opts.path == '/api/analytics/admin/platform') {
            return _json({
              'totalRevenue': 125000,
              'refundedAmount': 1200,
              'totalBookings': 240,
              'completedBookings': 210,
              'pendingBookings': 10,
              'cancelledBookings': 15,
              'noShowBookings': 5,
              'totalSalons': 18,
              'totalBranches': 32,
              'totalCustomers': 640,
              'totalBarbers': 54,
              'bookingsByStatus': {'COMPLETED': 210, 'PENDING': 10},
              'revenueByPaymentMethod': {'UPI': 90000, 'CASH': 35000},
            }, 200);
          }
          if (opts.path == '/api/admin/salons/paged') {
            return _json({
              'content': [
                {
                  'id': 's1',
                  'name': 'Kurly Studio Indiranagar',
                  'city': 'Bengaluru',
                  'state': 'Karnataka',
                  'email': 'contact@kurlystudio.in',
                  'status': 'PENDING',
                  'rating': 4.8,
                },
              ],
              'page': 0,
              'size': 20,
              'totalElements': 1,
              'totalPages': 1,
              'hasNext': false,
              'hasPrevious': false,
            }, 200);
          }
          if (opts.path == '/api/offers/admin') {
            return _json([
              {
                'id': 'go1',
                'name': 'Kurly Welcome 15%',
                'description': 'Global welcome discount',
                'couponCode': 'WELCOME15',
                'discountType': 'PERCENTAGE',
                'discountValue': 15,
                'active': true,
                'usedCount': 24,
              },
            ], 200);
          }
          if (opts.path == '/api/users/paged') {
            return _json({
              'content': [
                {
                  'id': 'u1',
                  'name': 'Riya Verma',
                  'email': 'riya@example.com',
                  'phone': '9876501234',
                  'role': 'CUSTOMER',
                  'active': true,
                },
              ],
              'page': 0,
              'size': 20,
              'totalElements': 1,
              'totalPages': 1,
              'hasNext': false,
              'hasPrevious': false,
            }, 200);
          }
          if (opts.path == '/api/notifications/unread-count') {
            return _json({'unreadCount': 2}, 200);
          }
          return _json([], 200);
        });

        final adminScreens = [
          const LoginScreen(),
          const AdminPlatformScreen(),
          const AdminSalonsScreen(),
          const AdminOffersScreen(),
          const AdminFinanceScreen(initialCustomerId: 'u1'),
          const AdminUsersScreen(),
        ];

        for (final size in const [Size(320, 568), Size(1600, 900)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          for (final screen in adminScreens) {
            await tester.pumpWidget(
              await _wrapScreen(
                prefs: prefs,
                flavor: AppFlavor.admin,
                extraOverrides: [
                  adminRepositoryProvider
                      .overrideWithValue(AdminRepository(client)),
                  authRepositoryProvider
                      .overrideWithValue(AuthRepository(client)),
                  notificationRepositoryProvider
                      .overrideWithValue(NotificationRepository(client)),
                ],
                child: screen,
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 350));
            expect(tester.takeException(), isNull, reason: 'Failed on $screen at $size');
          }
        }
        expect(find.text('Register'), findsNothing);
      },
    );
  });
}
