import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/storage/token_storage.dart';
import 'package:kurly_saloon/data/repositories/admin_repository.dart';
import 'package:kurly_saloon/data/repositories/customer_repository.dart';
import 'package:kurly_saloon/data/repositories/owner_salon_repository.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';

class _InMemoryTokenStorage extends TokenStorage {
  AuthSession? _session;

  _InMemoryTokenStorage(this._session);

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

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

ResponseBody _jsonBody(Object data, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('API Exception & PagedResponse', () {
    test('parses GlobalExceptionHandler validationErrors and 429 retryAfter', () {
      final res = Response<dynamic>(
        requestOptions: RequestOptions(path: '/api/reviews'),
        statusCode: 400,
        headers: Headers.fromMap({
          'retry-after': ['15'],
        }),
        data: {
          'timestamp': '2026-12-22T18:10:00.123Z',
          'status': 400,
          'error': 'Bad Request',
          'message': 'Validation failed',
          'path': '/api/reviews',
          'validationErrors': {'rating': 'Rating cannot exceed 5'},
        },
      );
      final ex = ApiException.fromResponse(res);
      expect(ex.statusCode, 400);
      expect(ex.retryAfterSeconds, 15);
      expect(ex.fieldError('rating'), 'Rating cannot exceed 5');
      expect(ex.displayMessage, 'Rating cannot exceed 5');
    });

    test('parses PagedResponse<SalonModel> accurately', () {
      final paged = PagedResponse.fromJson(
        {
          'content': [
            {
              'id': 's1',
              'name': 'Velvet Cuts',
              'city': 'Bengaluru',
              'status': 'APPROVED',
              'isOpen': true,
              'rating': 4.8,
              'totalReviews': 42,
              'distanceKm': 1.4,
            }
          ],
          'page': 0,
          'size': 20,
          'totalElements': 1,
          'totalPages': 1,
          'hasNext': false,
          'hasPrevious': false,
        },
        SalonModel.fromJson,
      );
      expect(paged.content.length, 1);
      expect(paged.content.first.name, 'Velvet Cuts');
      expect(paged.content.first.distanceKm, 1.4);
      expect(paged.content.first.status, SalonStatus.approved);
    });
  });

  group('Audit Caveats & Single-Flight Refresh', () {
    test('CustomerRepository.getProfile returns null gracefully on 404', () async {
      final storage = _InMemoryTokenStorage(
        const AuthSession(
          userId: 'u1',
          name: 'Riya',
          email: 'riya@example.com',
          role: UserRole.customer,
          accessToken: 'jwt-1',
          refreshToken: 'ref-1',
        ),
      );
      final client = ApiClient(
        baseUrl: 'http://10.0.2.2:8080',
        tokenStorage: storage,
        onSessionExpired: () {},
      );
      client.dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        return _jsonBody({'status': 404, 'message': 'Profile not found'}, 404);
      });

      final repo = CustomerRepository(client);
      final profile = await repo.getProfile();
      expect(profile, isNull);
    });

    test('OwnerSalonRepository.deleteBranch parses text/plain 200 OK cleanly',
        () async {
      final storage = _InMemoryTokenStorage(
        const AuthSession(
          userId: 'u2',
          name: 'Owner',
          email: 'owner@example.com',
          role: UserRole.salonOwner,
          accessToken: 'jwt-1',
          refreshToken: 'ref-1',
        ),
      );
      final client = ApiClient(
        baseUrl: 'http://10.0.2.2:8080',
        tokenStorage: storage,
        onSessionExpired: () {},
      );
      client.dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          'Branch deleted successfully',
          200,
          headers: {
            Headers.contentTypeHeader: ['text/plain'],
          },
        );
      });

      final repo = OwnerSalonRepository(client);
      final result = await repo.deleteBranch('b1');
      expect(result, 'Branch deleted successfully');
    });

    test('concurrent 401s perform single-flight refresh without reuse revocation',
        () async {
      final storage = _InMemoryTokenStorage(
        const AuthSession(
          userId: 'u1',
          name: 'Riya',
          email: 'riya@example.com',
          role: UserRole.customer,
          accessToken: 'old-jwt',
          refreshToken: 'old-refresh',
        ),
      );

      var refreshCalls = 0;
      final client = ApiClient(
        baseUrl: 'http://10.0.2.2:8080',
        tokenStorage: storage,
        onSessionExpired: () {},
      );

      final adapter = _FakeHttpClientAdapter((options) async {
        if (options.path == '/api/auth/refresh') {
          refreshCalls++;
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return _jsonBody({
            'userId': 'u1',
            'name': 'Riya',
            'email': 'riya@example.com',
            'role': 'CUSTOMER',
            'accessToken': 'new-jwt',
            'refreshToken': 'new-refresh',
            'tokenType': 'Bearer',
          }, 200);
        }
        final authHeader = options.headers['Authorization']?.toString();
        if (authHeader == 'Bearer old-jwt') {
          return _jsonBody({'status': 401, 'message': 'Expired'}, 401);
        }
        return _jsonBody({'ok': true, 'path': options.path}, 200);
      });

      client.dio.httpClientAdapter = adapter;
      client.refreshDio.httpClientAdapter = adapter;

      final responses = await Future.wait([
        client.dio.get<dynamic>('/api/bookings/my-bookings'),
        client.dio.get<dynamic>('/api/notifications/unread-count'),
      ]);

      expect(refreshCalls, 1);
      expect(responses[0].data['ok'], isTrue);
      expect(responses[1].data['ok'], isTrue);
      final updated = await storage.readSession();
      expect(updated?.accessToken, 'new-jwt');
      expect(updated?.refreshToken, 'new-refresh');
    });
  });

  group('Web Admin Flavor & Postman AdminRepository Endpoints', () {
    test('enforces strict role boundaries between Admin Web and Partner Mobile apps', () {
      expect(AppFlavor.admin.allowsRole(UserRole.admin), isTrue);
      expect(AppFlavor.admin.allowsRole(UserRole.salonOwner), isFalse);
      expect(AppFlavor.admin.allowsRole(UserRole.customer), isFalse);
      expect(AppFlavor.admin.allowsRegistration, isFalse);
      expect(AppFlavor.admin.allowsGuestExplore, isFalse);

      expect(AppFlavor.partner.allowsRole(UserRole.salonOwner), isTrue);
      expect(AppFlavor.partner.allowsRole(UserRole.barber), isTrue);
      expect(AppFlavor.partner.allowsRole(UserRole.admin), isFalse);
    });

    test('executes Admin health, actuator, wallet, coins, global offers & dispute refund endpoints',
        () async {
      final storage = _InMemoryTokenStorage(
        const AuthSession(
          userId: 'adm1',
          name: 'Admin',
          email: 'admin@kurlysaloon.in',
          role: UserRole.admin,
          accessToken: 'adm-jwt',
          refreshToken: 'adm-ref',
        ),
      );
      final client = ApiClient(
        baseUrl: 'http://localhost:8080',
        tokenStorage: storage,
        onSessionExpired: () {},
      );
      final recorded = <String>[];
      client.dio.httpClientAdapter = _FakeHttpClientAdapter((opts) async {
        recorded.add('${opts.method} ${opts.path}');
        if (opts.path == '/api/health') {
          return _jsonBody({'status': 'UP', 'database': 'UP'}, 200);
        }
        if (opts.path == '/actuator/health') {
          return _jsonBody({
            'status': 'UP',
            'components': {
              'mongo': {'status': 'UP'},
            },
          }, 200);
        }
        if (opts.path == '/actuator/metrics') {
          return _jsonBody({
            'names': ['process.uptime', 'jvm.memory.used'],
          }, 200);
        }
        if (opts.path == '/actuator/metrics/process.uptime') {
          return _jsonBody({
            'name': 'process.uptime',
            'baseUnit': 'seconds',
            'measurements': [
              {'statistic': 'VALUE', 'value': 123.4},
            ],
          }, 200);
        }
        if (opts.path == '/api/wallet/admin/cust-1/adjust') {
          return _jsonBody({'balance': 500, 'credit': true, 'amount': 500}, 200);
        }
        if (opts.path == '/api/coins/admin/cust-1/adjust') {
          return _jsonBody({'coinBalance': 100, 'coins': 100}, 200);
        }
        if (opts.path == '/api/coins/admin/expire') {
          return _jsonBody({'expiredAccounts': 2, 'expiredCoins': 40}, 200);
        }
        if (opts.path == '/api/offers/admin' && opts.method == 'POST') {
          return _jsonBody({
            'id': 'go-1',
            'name': 'Kurly Welcome 15%',
            'couponCode': 'WELCOME15',
            'scope': 'GLOBAL_OFFERS',
            'discountType': 'PERCENTAGE',
            'discountValue': 15,
            'active': true,
          }, 201);
        }
        if (opts.path == '/api/offers/admin/go-1/activate') {
          return _jsonBody({'id': 'go-1', 'name': 'Kurly Welcome 15%', 'active': true}, 200);
        }
        if (opts.path == '/api/offers/admin/go-1/usages') {
          return _jsonBody([
            {
              'id': 'u1',
              'customerName': 'Riya',
              'bookingId': 'bk1',
              'discountAmount': 75,
            },
          ], 200);
        }
        if (opts.path == '/api/offers/admin/go-1/performance') {
          return _jsonBody({
            'totalRedemptions': 14,
            'totalDiscountGiven': 1050,
            'totalRevenueGenerated': 9200,
          }, 200);
        }
        if (opts.path == '/api/checkout/refund/admin/bookings/bk-99') {
          return _jsonBody({
            'bookingId': 'bk-99',
            'refundedAmount': 599,
            'status': 'REFUNDED',
          }, 200);
        }
        return _jsonBody({}, 404);
      });

      final repo = AdminRepository(client);
      final apiHealth = await repo.getApiHealth();
      final actHealth = await repo.getActuatorHealth();
      final metrics = await repo.getActuatorMetricNames();
      final metric = await repo.getActuatorMetricDetail('process.uptime');
      final walletRes = await repo.adjustCustomerWallet(
        customerId: 'cust-1',
        credit: true,
        amount: 500,
        reason: 'Welcome bonus',
      );
      final coinsRes = await repo.adjustCustomerCoins(
        customerId: 'cust-1',
        credit: true,
        coins: 100,
        reason: 'Promo bonus',
      );
      final expireRes = await repo.expireDueCoins();
      final offer = await repo.createGlobalOffer(
        name: 'Kurly Welcome 15%',
        couponCode: 'WELCOME15',
        discountValue: 15,
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2027, 1, 1),
      );
      final activated = await repo.setGlobalOfferActive(offer.id, true);
      final usages = await repo.getGlobalOfferUsages(offer.id);
      final perf = await repo.getGlobalOfferPerformance(offer.id);
      final refund = await repo.refundBookingAdmin(
        bookingId: 'bk-99',
        reason: 'Dispute settled',
      );

      expect(apiHealth.isUp, isTrue);
      expect(actHealth.database, 'UP');
      expect(metrics, contains('process.uptime'));
      expect(metric.measurements.first.value, closeTo(123.4, 0.01));
      expect(walletRes.balance, 500);
      expect(coinsRes.coinBalance, 100);
      expect(expireRes.expiredCoins, 40);
      expect(offer.couponCode, 'WELCOME15');
      expect(activated.isActive, isTrue);
      expect(usages.first.discountAmount, 75);
      expect(perf.totalRedemptions, 14);
      expect(refund.refundedAmount, 599);
      expect(recorded.length, 12);
    });
  });
}
