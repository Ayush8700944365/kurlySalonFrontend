import 'package:flutter_test/flutter_test.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/storage/token_storage.dart';
import 'package:kurly_saloon/data/repositories/auth_repository.dart';
import 'package:kurly_saloon/data/repositories/barber_repository.dart';
import 'package:kurly_saloon/data/repositories/booking_repository.dart';
import 'package:kurly_saloon/data/repositories/customer_repository.dart';
import 'package:kurly_saloon/data/repositories/notification_repository.dart';
import 'package:kurly_saloon/data/repositories/owner_catalog_barber_repository.dart';
import 'package:kurly_saloon/data/repositories/owner_operations_repository.dart';
import 'package:kurly_saloon/data/repositories/owner_salon_repository.dart';
import 'package:kurly_saloon/data/repositories/payment_review_repository.dart';
import 'package:kurly_saloon/data/repositories/public_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/customer_models.dart';

const bool _runLive = bool.fromEnvironment('RUN_LIVE_BACKEND_TESTS');
const String _baseUrl = String.fromEnvironment(
  'LIVE_BASE_URL',
  defaultValue: 'http://127.0.0.1:8080',
);

class _MemoryTokenStorage extends TokenStorage {
  AuthSession? _session;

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

void main() {
  if (!_runLive) {
    test('live backend smoke suite skipped unless RUN_LIVE_BACKEND_TESTS=true',
        () {
      expect(_runLive, isFalse);
    });
    return;
  }

  late _MemoryTokenStorage tokenStorage;
  late int expiredCount;
  late ApiClient client;
  late AuthRepository authRepo;
  late PublicRepository publicRepo;
  late CustomerRepository customerRepo;
  late BookingRepository bookingRepo;
  late PaymentReviewRepository paymentRepo;
  late NotificationRepository notificationRepo;
  late OwnerSalonRepository ownerSalonRepo;
  late OwnerCatalogBarberRepository ownerCatalogRepo;
  late OwnerOperationsRepository ownerOpsRepo;
  late BarberRepository barberRepo;

  setUp(() {
    tokenStorage = _MemoryTokenStorage();
    expiredCount = 0;
    client = ApiClient(
      baseUrl: _baseUrl,
      tokenStorage: tokenStorage,
      onSessionExpired: () => expiredCount++,
    );
    authRepo = AuthRepository(client);
    publicRepo = PublicRepository(client);
    customerRepo = CustomerRepository(client);
    bookingRepo = BookingRepository(client);
    paymentRepo = PaymentReviewRepository(client);
    notificationRepo = NotificationRepository(client);
    ownerSalonRepo = OwnerSalonRepository(client);
    ownerCatalogRepo = OwnerCatalogBarberRepository(client);
    ownerOpsRepo = OwnerOperationsRepository(client);
    barberRepo = BarberRepository(client);
  });

  test('1. Health & Public Discovery endpoints parse live Spring Boot responses',
      () async {
    final health = await authRepo.checkHealth();
    expect(health['status'], 'UP');
    expect(health['database'], 'UP');

    final salons = await publicRepo.getPublicSalons();
    final searched = await publicRepo.searchSalons(page: 0, size: 10);
    expect(searched.page, 0);

    if (salons.isNotEmpty) {
      final firstSalon = salons.first;
      final branches = await publicRepo.getSalonBranches(firstSalon.id);
      await publicRepo.getSalonReviews(firstSalon.id);
      if (branches.isNotEmpty) {
        final branch = branches.first;
        final services = await publicRepo.getBranchServices(branch.id);
        final barbers = await publicRepo.getBranchBarbers(branch.id);
        final queue = await publicRepo.getBranchQueue(branch.id);
        expect(queue.branchId, branch.id);
        await publicRepo.getBranchReviews(branch.id);
        if (services.isNotEmpty && barbers.isNotEmpty) {
          final slots = await publicRepo.getBranchSlots(
            branchId: branch.id,
            barberProfileId: barbers.first.barberProfileId,
            offeringId: services.first.offeringId,
            date: DateTime.now().add(const Duration(days: 1)),
          );
          expect(slots.branchId, branch.id);
        }
      }
    }
  });

  test(
      '2. Customer registration, login, 404->PUT->GET profile, bookings, notifications, single-flight refresh & logout',
      () async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final email = 'smoke_cust_$ts@example.com';
    const pass = 'TestPass@123';

    final reg = await authRepo.registerCustomer(
      name: 'Smoke Customer',
      email: email,
      phone: '9876500001',
      password: pass,
    );
    expect(reg.role, UserRole.customer);

    final session = await authRepo.login(email: email, password: pass);
    expect(session.role, UserRole.customer);
    await tokenStorage.saveSession(session);

    final me = await authRepo.getMe();
    expect(me.email, email);

    // Audit Finding #4: 404 on first GET /api/customers/profile returns null cleanly
    final initialProfile = await customerRepo.getProfile();
    expect(initialProfile, isNull);

    // Exact Java LocalDateTime serialization check via PUT /api/customers/profile
    final updatedProfile = await customerRepo.upsertProfile(
      CustomerProfileModel(
        gender: 'Male',
        dateOfBirth: DateTime(1998, 5, 14),
        city: 'Bengaluru',
        state: 'Karnataka',
        pincode: '560001',
      ),
    );
    expect(updatedProfile.city, 'Bengaluru');

    final fetchedProfile = await customerRepo.getProfile();
    expect(fetchedProfile?.pincode, '560001');

    final myBookings = await bookingRepo.getMyBookingsPaged();
    expect(myBookings.content, isEmpty);

    final myPayments = await paymentRepo.getMyPayments();
    expect(myPayments, isEmpty);

    final myReviews = await paymentRepo.getMyReviews();
    expect(myReviews, isEmpty);

    final unread = await notificationRepo.getUnreadCount();
    expect(unread, greaterThanOrEqualTo(0));
    await notificationRepo.getPaged();

    // Verify customer is forbidden on admin route (403)
    await expectLater(
      client.dio.get<dynamic>('/api/admin/salons'),
      throwsA(anything),
    );

    // Verify concurrent single-flight refresh rotation against real backend!
    final refreshedPair = await Future.wait([
      client.refreshSessionSingleFlight(),
      client.refreshSessionSingleFlight(),
    ]);
    expect(refreshedPair[0]?.accessToken, isNotEmpty);
    expect(
      refreshedPair[0]?.refreshToken,
      equals(refreshedPair[1]?.refreshToken),
    );
    expect(refreshedPair[0]?.refreshToken, isNot(equals(session.refreshToken)));
    expect(expiredCount, 0);

    // Forgot-password dev OTP check (if dev flag enabled on backend)
    final forgot = await authRepo.forgotPassword(email);
    if (forgot.devOtp != null && forgot.devOtp!.isNotEmpty) {
      const newPass = 'ResetPass@123';
      await authRepo.resetPassword(
        email: email,
        otp: forgot.devOtp!,
        newPassword: newPass,
      );
      final reLogin = await authRepo.login(email: email, password: newPass);
      await tokenStorage.saveSession(reLogin);
    }

    await authRepo.logout(
      refreshToken: (await tokenStorage.readSession())?.refreshToken,
    );
    await tokenStorage.clearSession();
  });

  test(
      '3. Salon Owner & Barber full CRUD, branch text/plain delete, availability, shift & analytics',
      () async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final ownerEmail = 'smoke_owner_$ts@example.com';
    final barberEmail = 'smoke_barber_$ts@example.com';
    const pass = 'OwnerPass@123';

    final reg = await authRepo.registerSalonOwner(
      name: 'Smoke Owner',
      email: ownerEmail,
      phone: '9876500002',
      password: pass,
    );
    expect(reg.role, UserRole.salonOwner);

    final ownerSession = await authRepo.login(email: ownerEmail, password: pass);
    await tokenStorage.saveSession(ownerSession);

    final salon = await ownerSalonRepo.createSalon(
      name: 'Smoke Test Salon $ts',
      description: 'Automated integration verification salon',
      phone: '9876543210',
      email: 'salon_$ts@example.com',
      address: '100 MG Road',
      city: 'Bengaluru',
      state: 'Karnataka',
      pincode: '560001',
      latitude: 12.9716,
      longitude: 77.5946,
      openingTime: '09:00:00',
      closingTime: '21:00:00',
    );
    expect(salon.status, SalonStatus.pending);

    try {
      // Branch create (200 OK)
      final branch = await ownerSalonRepo.createBranch(
        salon.id,
        branchName: 'MG Road Branch',
        phone: '9876543211',
        email: 'branch_$ts@example.com',
        address: '100 MG Road',
        city: 'Bengaluru',
        state: 'Karnataka',
        pincode: '560001',
        latitude: 12.9716,
        longitude: 77.5946,
        openingTime: '09:00',
        closingTime: '21:00',
      );
      expect(branch.branchName, 'MG Road Branch');

      // Audit Finding #3: Branch status true resets isOpen=false
      final toggledBranch = await ownerSalonRepo.setBranchStatus(branch.id, true);
      expect(toggledBranch.isOpen, isFalse);

      // Master Service & Branch Offering
      final service = await ownerCatalogRepo.createMasterService(
        salon.id,
        serviceName: 'Classic Fade',
        category: 'Haircut',
        defaultPrice: 400,
        defaultDurationMinutes: 30,
      );
      final offering = await ownerCatalogRepo.assignServiceToBranch(
        branchId: branch.id,
        serviceId: service.id,
        price: 450,
        durationMinutes: 30,
      );
      expect(offering.price, 450);

      // Barber creation, assignment & weekly schedule
      final barber = await ownerCatalogRepo.createBarber(
        salon.id,
        name: 'Smoke Barber',
        email: barberEmail,
        phone: '9876500003',
        password: pass,
        experienceYears: 4,
        specializations: const ['Fade', 'Beard'],
        serviceIds: [service.id],
      );
      await ownerCatalogRepo.assignBarberToBranch(
        barberProfileId: barber.barberProfileId,
        branchId: branch.id,
      );
      final avail = await ownerCatalogRepo.upsertAvailability(
        barberProfileId: barber.barberProfileId,
        branchId: branch.id,
        isUpdate: false,
        daySchedules: const [
          DayScheduleModel(
            dayOfWeek: 'MONDAY',
            openingTime: '09:00:00',
            closingTime: '21:00:00',
            breakSlots: [
              BreakSlotModel(startTime: '13:00:00', endTime: '14:00:00'),
            ],
          ),
        ],
      );
      expect(avail.daySchedules.length, 1);

      // Owner analytics & branch endpoints
      final summary = await ownerOpsRepo.getOwnerSummary(
        from: DateTime.now().subtract(const Duration(days: 7)),
        to: DateTime.now(),
      );
      expect(summary.totalSalons, greaterThanOrEqualTo(1));
      await ownerOpsRepo.getPendingBookings(branch.id);
      await ownerOpsRepo.getBranchBookingsPaged(branch.id);
      await ownerOpsRepo.getBranchPayments(branch.id);

      // Switch to Barber session and test Barber Shift endpoints
      final barberSession =
          await authRepo.login(email: barberEmail, password: pass);
      await tokenStorage.saveSession(barberSession);

      final me = await barberRepo.getMyProfile();
      expect(me.barberProfileId, barber.barberProfileId);

      final checkedIn = await barberRepo.checkIn(branch.id);
      expect(checkedIn.status, BarberLiveStatusValue.onDuty);

      final availStatus = await barberRepo.updateLiveStatus(
        branch.id,
        BarberLiveStatusValue.available,
      );
      expect(availStatus.status, BarberLiveStatusValue.available);

      final tempUnavail = await barberRepo.updateLiveStatus(
        branch.id,
        BarberLiveStatusValue.temporarilyUnavailable,
      );
      expect(tempUnavail.status, BarberLiveStatusValue.temporarilyUnavailable);

      final backAvail = await barberRepo.updateLiveStatus(
        branch.id,
        BarberLiveStatusValue.available,
      );
      expect(backAvail.status, BarberLiveStatusValue.available);

      final checkedOut = await barberRepo.checkOut(branch.id);
      expect(checkedOut.status, BarberLiveStatusValue.checkedOut);

      await barberRepo.getMyBookingsPaged();

      // Switch back to Owner and verify plain-text DELETE /api/branches/{branchId}
      await tokenStorage.saveSession(ownerSession);
      final delMsg = await ownerSalonRepo.deleteBranch(branch.id);
      expect(delMsg.toLowerCase(), contains('deleted'));
    } finally {
      // Cascade clean up smoke test salon
      await tokenStorage.saveSession(ownerSession);
      await ownerSalonRepo.deleteSalon(salon.id);
      await authRepo.logout(refreshToken: ownerSession.refreshToken);
      await tokenStorage.clearSession();
    }
  });

  test('4. Unauthenticated protected call and invalid login fail cleanly',
      () async {
    await expectLater(
      bookingRepo.getMyBookings(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
    await expectLater(
      authRepo.login(
        email: 'nonexistent_${DateTime.now().millisecondsSinceEpoch}@example.com',
        password: 'wrongpassword',
      ),
      throwsA(isA<ApiException>()),
    );
  });
}
