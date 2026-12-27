import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/constants/app_constants.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/admin_operations_models.dart';
import 'package:kurly_saloon/domain/models/admin_user_models.dart';
import 'package:kurly_saloon/domain/models/analytics_models.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/domain/models/wallet_offers_models.dart';

class AdminRepository {
  AdminRepository(this._client);

  final ApiClient _client;

  // ---------------------------------------------------------------------------
  // Section 01 & 12: Health, Actuator & Analytics
  // ---------------------------------------------------------------------------

  Future<AdminHealthModel> getApiHealth() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.health);
        return AdminHealthModel.fromJson(asJsonMap(res.data));
      });

  Future<AdminHealthModel> getActuatorHealth() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.actuatorHealth);
        return AdminHealthModel.fromJson(asJsonMap(res.data));
      });

  Future<List<String>> getActuatorMetricNames() => runApiCall(() async {
        final res =
            await _client.dio.get<dynamic>(ApiEndpoints.actuatorMetrics);
        final map = asJsonMap(res.data);
        final names = map['names'];
        if (names is List) {
          return names.map((e) => e.toString()).toList()..sort();
        }
        return const [];
      });

  Future<ActuatorMetricDetailModel> getActuatorMetricDetail(
    String metricName,
  ) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.actuatorMetricByName(metricName),
        );
        return ActuatorMetricDetailModel.fromJson(asJsonMap(res.data));
      });

  Future<AnalyticsSummaryModel> getPlatformAnalytics({
    DateTime? from,
    DateTime? to,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.adminPlatformAnalytics,
          queryParameters: {
            if (from != null) 'from': DateTimeUtils.formatLocalDate(from),
            if (to != null) 'to': DateTimeUtils.formatLocalDate(to),
          },
        );
        return AnalyticsSummaryModel.fromJson(asJsonMap(res.data));
      });

  // ---------------------------------------------------------------------------
  // Section 03: Salons & Moderation
  // ---------------------------------------------------------------------------

  Future<List<SalonModel>> getAllSalons() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.adminSalons);
        return parseJsonList(res.data, SalonModel.fromJson);
      });

  Future<PagedResponse<SalonModel>> getSalonsPaged({
    SalonStatus? status,
    int page = 0,
    int size = AppConstants.defaultPageSize,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.adminSalonsPaged,
          queryParameters: {
            if (status != null) 'status': status.apiValue,
            'page': page,
            'size': size,
          },
        );
        return parsePagedJson(res.data, SalonModel.fromJson);
      });

  Future<SalonModel> updateSalonStatus(String salonId, SalonStatus status) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.adminUpdateSalonStatus(salonId),
          queryParameters: {'status': status.apiValue},
        );
        return SalonModel.fromJson(asJsonMap(res.data));
      });

  // ---------------------------------------------------------------------------
  // Section 14 & 15: Wallet & Coins Admin Controls
  // ---------------------------------------------------------------------------

  Future<AdminWalletAdjustResultModel> adjustCustomerWallet({
    required String customerId,
    required bool credit,
    required double amount,
    required String reason,
    String? idempotencyKey,
  }) =>
      runApiCall(() async {
        final idem = (idempotencyKey ?? '').trim().isNotEmpty
            ? idempotencyKey!.trim()
            : 'ADMIN-WALLET-${DateTime.now().millisecondsSinceEpoch}';
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.adminWalletAdjust(customerId),
          data: {
            'credit': credit,
            'amount': amount,
            'idempotencyKey': idem,
            'reason': reason.trim(),
          },
        );
        return AdminWalletAdjustResultModel.fromJson(asJsonMap(res.data));
      });

  Future<AdminCoinsAdjustResultModel> adjustCustomerCoins({
    required String customerId,
    required bool credit,
    required int coins,
    bool promotional = true,
    required String reason,
    String? idempotencyKey,
  }) =>
      runApiCall(() async {
        final idem = (idempotencyKey ?? '').trim().isNotEmpty
            ? idempotencyKey!.trim()
            : 'ADMIN-COINS-${DateTime.now().millisecondsSinceEpoch}';
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.adminCoinsAdjust(customerId),
          data: {
            'credit': credit,
            'coins': coins,
            'promotional': promotional,
            'idempotencyKey': idem,
            'reason': reason.trim(),
          },
        );
        return AdminCoinsAdjustResultModel.fromJson(asJsonMap(res.data));
      });

  Future<AdminCoinsExpireResultModel> expireDueCoins() => runApiCall(() async {
        final res =
            await _client.dio.post<dynamic>(ApiEndpoints.adminCoinsExpire);
        return AdminCoinsExpireResultModel.fromJson(asJsonMap(res.data));
      });

  // ---------------------------------------------------------------------------
  // Section 16: Global Offers Engine
  // ---------------------------------------------------------------------------

  Future<List<OfferModel>> getGlobalOffers() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.offersAdmin);
        return parseFlexList(res.data, OfferModel.fromJson);
      });

  Future<OfferModel> createGlobalOffer({
    required String name,
    String? description,
    String? couponCode,
    String discountType = 'PERCENTAGE',
    required double discountValue,
    double? maxDiscount,
    double? minBookingAmount,
    required DateTime startDate,
    required DateTime endDate,
    int? usageLimit,
    int? perCustomerUsageLimit,
    bool stackable = false,
    bool active = true,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.offersAdmin,
          data: {
            'name': name.trim(),
            if (description != null && description.trim().isNotEmpty)
              'description': description.trim(),
            'scope': 'GLOBAL_OFFERS',
            'discountType': discountType,
            'discountValue': discountValue,
            'maxDiscount': ?maxDiscount,
            'minBookingAmount': ?minBookingAmount,
            if (couponCode != null && couponCode.trim().isNotEmpty)
              'couponCode': couponCode.trim().toUpperCase(),
            'startDate': DateTimeUtils.formatLocalDateTime(startDate),
            'endDate': DateTimeUtils.formatLocalDateTime(endDate),
            'usageLimit': ?usageLimit,
            'perCustomerUsageLimit': ?perCustomerUsageLimit,
            'stackable': stackable,
            'active': active,
          },
        );
        return OfferModel.fromJson(asJsonMap(res.data));
      });

  Future<OfferModel> updateGlobalOffer(
    String offerId,
    Map<String, dynamic> patch,
  ) =>
      runApiCall(() async {
        final res = await _client.dio.put<dynamic>(
          ApiEndpoints.offersAdminById(offerId),
          data: patch,
        );
        return OfferModel.fromJson(asJsonMap(res.data));
      });

  Future<OfferModel> setGlobalOfferActive(String offerId, bool active) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          active
              ? ApiEndpoints.offersAdminActivate(offerId)
              : ApiEndpoints.offersAdminDeactivate(offerId),
        );
        return OfferModel.fromJson(asJsonMap(res.data));
      });

  Future<void> deleteGlobalOffer(String offerId) => runApiCall(() async {
        await _client.dio.delete<dynamic>(ApiEndpoints.offersAdminById(offerId));
      });

  Future<List<AdminOfferUsageModel>> getGlobalOfferUsages(String offerId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.offersAdminUsages(offerId));
        return parseFlexList(res.data, AdminOfferUsageModel.fromJson);
      });

  Future<OfferPerformanceModel> getGlobalOfferPerformance(String offerId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.offersAdminPerformance(offerId));
        return OfferPerformanceModel.fromJson(asJsonMap(res.data));
      });

  // ---------------------------------------------------------------------------
  // Section 19: Coordinated Dispute Refund Override
  // ---------------------------------------------------------------------------

  Future<AdminDisputeRefundResultModel> refundBookingAdmin({
    required String bookingId,
    required String reason,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.checkoutRefundAdmin(bookingId),
          data: {'reason': reason.trim()},
        );
        return AdminDisputeRefundResultModel.fromJson(asJsonMap(res.data));
      });

  // ---------------------------------------------------------------------------
  // Section 20: Admin Users CRUD
  // ---------------------------------------------------------------------------

  Future<List<AdminUserModel>> getUsers() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.adminUsers);
        return parseFlexList(res.data, AdminUserModel.fromJson);
      });

  Future<PagedResponse<AdminUserModel>> getUsersPaged({
    int page = 0,
    int size = AppConstants.defaultPageSize,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.adminUsersPaged,
          queryParameters: {'page': page, 'size': size},
        );
        return parsePagedJson(res.data, AdminUserModel.fromJson);
      });

  Future<AdminUserModel> getUserById(String userId) => runApiCall(() async {
        final res =
            await _client.dio.get<dynamic>(ApiEndpoints.adminUserById(userId));
        return AdminUserModel.fromJson(asJsonMap(res.data));
      });

  Future<AdminUserModel> createUser(AdminUserModel user, String password) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.adminUsers,
          data: user.toJson(password: password),
        );
        return AdminUserModel.fromJson(asJsonMap(res.data));
      });

  Future<AdminUserModel> updateUser(
    String userId,
    AdminUserModel user, {
    String? password,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.put<dynamic>(
          ApiEndpoints.adminUserById(userId),
          data: user.toJson(password: password),
        );
        return AdminUserModel.fromJson(asJsonMap(res.data));
      });

  Future<void> deleteUser(String userId) => runApiCall(() async {
        await _client.dio.delete<dynamic>(ApiEndpoints.adminUserById(userId));
      });
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(apiClientProvider));
});
