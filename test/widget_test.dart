import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kurly_saloon/app.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/storage/token_storage.dart';
import 'package:kurly_saloon/data/repositories/auth_repository.dart';
import 'package:kurly_saloon/data/repositories/public_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/features/auth/auth_provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockPublicRepository extends Mock implements PublicRepository {}

class _MockTokenStorage extends Mock implements TokenStorage {}

void main() {
  late _MockAuthRepository mockAuthRepo;
  late _MockPublicRepository mockPublicRepo;
  late _MockTokenStorage mockTokenStorage;

  setUpAll(() {
    registerFallbackValue(
      const AuthSession(
        userId: 'fallback',
        name: 'Fallback User',
        email: 'fallback@example.com',
        role: UserRole.customer,
        accessToken: 'jwt',
        refreshToken: 'refresh',
      ),
    );
  });

  setUp(() {
    mockAuthRepo = _MockAuthRepository();
    mockPublicRepo = _MockPublicRepository();
    mockTokenStorage = _MockTokenStorage();

    when(() => mockTokenStorage.readSession()).thenAnswer((_) async => null);
    when(() => mockTokenStorage.saveSession(any())).thenAnswer((_) async {});
    when(() => mockTokenStorage.clearSession()).thenAnswer((_) async {});

    when(() => mockPublicRepo.getPublicSalons(isOpen: any(named: 'isOpen')))
        .thenAnswer(
      (_) async => const [
        SalonModel(
          id: 's1',
          name: 'Atelier Velvet Salon',
          city: 'Bengaluru',
          isOpen: true,
          rating: 4.9,
          totalReviews: 120,
          openingTime: '09:00:00',
          closingTime: '21:00:00',
        ),
      ],
    );
    when(
      () => mockPublicRepo.searchSalons(
        query: any(named: 'query'),
        city: any(named: 'city'),
        isOpen: any(named: 'isOpen'),
        minRating: any(named: 'minRating'),
        lat: any(named: 'lat'),
        lng: any(named: 'lng'),
        radiusKm: any(named: 'radiusKm'),
        sortBy: any(named: 'sortBy'),
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer(
      (_) async => const PagedResponse<SalonModel>(
        content: [
          SalonModel(
            id: 's1',
            name: 'Atelier Velvet Salon',
            city: 'Bengaluru',
            isOpen: true,
            rating: 4.9,
            totalReviews: 120,
            distanceKm: 1.2,
            openingTime: '09:00:00',
            closingTime: '21:00:00',
          ),
        ],
        page: 0,
        size: 20,
        totalElements: 1,
        totalPages: 1,
        hasNext: false,
        hasPrevious: false,
      ),
    );
  });

  Future<SharedPreferences> createPrefs({bool seenOnboarding = true}) async {
    SharedPreferences.setMockInitialValues({
      'kurly_seen_onboarding': seenOnboarding,
    });
    return SharedPreferences.getInstance();
  }

  testWidgets('renders compact phone Explore screen with Bottom NavigationBar',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await createPrefs();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(mockAuthRepo),
          publicRepositoryProvider.overrideWithValue(mockPublicRepo),
          tokenStorageProvider.overrideWithValue(mockTokenStorage),
        ],
        child: const KurlySaloonApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Atelier Velvet Salon'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('switches adaptively to NavigationRail on tablet width >= 600',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await createPrefs();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(mockAuthRepo),
          publicRepositoryProvider.overrideWithValue(mockPublicRepo),
          tokenStorageProvider.overrideWithValue(mockTokenStorage),
        ],
        child: const KurlySaloonApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('shows onboarding carousel on first launch', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await createPrefs(seenOnboarding: false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(mockAuthRepo),
          publicRepositoryProvider.overrideWithValue(mockPublicRepo),
          tokenStorageProvider.overrideWithValue(mockTokenStorage),
        ],
        child: const KurlySaloonApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Explore Salons'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('partner flavor launches straight to Partner Login without guest browse',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await createPrefs(seenOnboarding: false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appFlavorProvider.overrideWithValue(AppFlavor.partner),
          authRepositoryProvider.overrideWithValue(mockAuthRepo),
          publicRepositoryProvider.overrideWithValue(mockPublicRepo),
          tokenStorageProvider.overrideWithValue(mockTokenStorage),
        ],
        child: const KurlySaloonApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KurlySaloon Partner'), findsOneWidget);
    expect(find.text('Browse Salons'), findsNothing);
    expect(find.text('Sign In'), findsOneWidget);
  });

  test('flavor guards reject mismatched roles during login', () async {
    when(
      () => mockAuthRepo.login(
        email: 'owner@salon.com',
        password: 'password123',
      ),
    ).thenAnswer(
      (_) async => const AuthSession(
        userId: 'o1',
        name: 'Owner',
        email: 'owner@salon.com',
        role: UserRole.salonOwner,
        accessToken: 'jwt',
        refreshToken: 'ref',
      ),
    );

    final customerContainer = ProviderContainer(
      overrides: [
        appFlavorProvider.overrideWithValue(AppFlavor.customer),
        authRepositoryProvider.overrideWithValue(mockAuthRepo),
        tokenStorageProvider.overrideWithValue(mockTokenStorage),
      ],
    );
    addTearDown(customerContainer.dispose);

    await expectLater(
      customerContainer
          .read(authProvider.notifier)
          .login(email: 'owner@salon.com', password: 'password123'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('KurlySaloon Partner'),
        ),
      ),
    );
    verifyNever(() => mockTokenStorage.saveSession(any()));
  });
}
