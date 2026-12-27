import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/wallet_offers_models.dart';

/// Real HTTP repository matching Postman Sections 14, 15, 16, and 19.
class WalletOffersRepository {
  WalletOffersRepository(this._client);

  final ApiClient _client;

  Future<WalletSummaryModel> createWallet() => runApiCall(() async {
        final res = await _client.dio.post<dynamic>(ApiEndpoints.walletCreate);
        return WalletSummaryModel.fromJson(asJsonMap(res.data));
      });

  Future<WalletSummaryModel?> getWalletSummary({bool autoCreate = true}) async {
    try {
      return await runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.wallet);
        return WalletSummaryModel.fromJson(asJsonMap(res.data));
      });
    } on ApiException catch (e) {
      if (e.isNotFound && autoCreate) {
        try {
          return await createWallet();
        } on ApiException catch (ce) {
          if (ce.isNotFound || ce.statusCode == 501) return null;
          rethrow;
        }
      }
      if (e.isNotFound || e.statusCode == 501) return null;
      rethrow;
    }
  }

  Future<List<WalletTransactionModel>> getWalletTransactions({
    int page = 0,
    int size = 20,
  }) async {
    try {
      return await runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.walletTransactions,
          queryParameters: {'page': page, 'size': size},
        );
        return parseFlexList(res.data, WalletTransactionModel.fromJson);
      });
    } on ApiException catch (e) {
      if (e.isNotFound || e.statusCode == 501) return const [];
      rethrow;
    }
  }

  Future<WalletTopupInitModel> initiateWalletTopup({
    required double amount,
    required String idempotencyKey,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.walletTopupInitiate,
          data: {
            'amount': amount,
            'idempotencyKey': idempotencyKey,
          },
        );
        return WalletTopupInitModel.fromJson(asJsonMap(res.data));
      });

  Future<WalletSummaryModel> verifyWalletTopup({
    required String gatewayOrderId,
    required String gatewayPaymentId,
    required String signature,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.walletTopupVerify,
          data: {
            'gatewayOrderId': gatewayOrderId,
            'gatewayPaymentId': gatewayPaymentId,
            'signature': signature,
          },
        );
        return WalletSummaryModel.fromJson(asJsonMap(res.data));
      });

  Future<CoinBalanceModel?> getCoinBalance() async {
    try {
      return await runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.coinsBalance);
        return CoinBalanceModel.fromJson(asJsonMap(res.data));
      });
    } on ApiException catch (e) {
      if (e.isNotFound || e.statusCode == 501) return null;
      rethrow;
    }
  }

  Future<List<WalletTransactionModel>> getCoinTransactions({
    int page = 0,
    int size = 20,
  }) async {
    try {
      return await runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.coinsTransactions,
          queryParameters: {'page': page, 'size': size},
        );
        return parseFlexList(res.data, WalletTransactionModel.fromJson);
      });
    } on ApiException catch (e) {
      if (e.isNotFound || e.statusCode == 501) return const [];
      rethrow;
    }
  }

  Future<List<OfferModel>?> getOffers({
    String? salonId,
    String? branchId,
  }) async {
    try {
      return await runApiCall(() async {
        if (salonId != null && salonId.isNotEmpty && branchId != null && branchId.isNotEmpty) {
          final res = await _client.dio.get<dynamic>(
            ApiEndpoints.offersActive,
            queryParameters: {'salonId': salonId, 'branchId': branchId},
          );
          return parseFlexList(res.data, OfferModel.fromJson);
        }
        if (salonId != null && salonId.isNotEmpty) {
          final res = await _client.dio.get<dynamic>(
            ApiEndpoints.offersSalon(salonId),
          );
          return parseFlexList(res.data, OfferModel.fromJson);
        }
        final res = await _client.dio.get<dynamic>(ApiEndpoints.offersGlobal);
        return parseFlexList(res.data, OfferModel.fromJson);
      });
    } on ApiException catch (e) {
      if (e.isNotFound || e.statusCode == 501) return null;
      rethrow;
    }
  }

  Future<CheckoutQuoteModel> validateCoupon({
    required String couponCode,
    required String salonId,
    required String branchId,
    required double bookingAmount,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.offersValidate,
          data: {
            'couponCode': couponCode.trim().toUpperCase(),
            'salonId': salonId,
            'branchId': branchId,
            'bookingAmount': bookingAmount,
          },
        );
        return CheckoutQuoteModel.fromJson(asJsonMap(res.data));
      });

  Future<CheckoutQuoteModel> calculateCoupon({
    required String couponCode,
    required String salonId,
    required String branchId,
    required double bookingAmount,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.offersCalculate,
          data: {
            'couponCode': couponCode.trim().toUpperCase(),
            'salonId': salonId,
            'branchId': branchId,
            'bookingAmount': bookingAmount,
          },
        );
        return CheckoutQuoteModel.fromJson(asJsonMap(res.data));
      });

  Future<void> applyOfferToBooking({
    required String bookingId,
    required String couponCode,
  }) =>
      runApiCall(() async {
        await _client.dio.post<dynamic>(
          ApiEndpoints.offersApply,
          data: {
            'bookingId': bookingId,
            'couponCode': couponCode.trim().toUpperCase(),
          },
        );
      });

  Future<List<OfferModel>?> getOwnerOffers(String salonId) async {
    try {
      return await runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.offersOwnerBySalon(salonId),
        );
        return parseFlexList(res.data, OfferModel.fromJson);
      });
    } on ApiException catch (e) {
      if (e.isNotFound || e.statusCode == 501) return null;
      rethrow;
    }
  }

  Future<OfferModel> createOwnerOffer({
    required String salonId,
    required String title,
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
    String scope = 'SALON_OFFERS',
    List<String> applicableBranchIds = const [],
    bool stackable = false,
    bool active = true,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.offersOwner,
          data: {
            'name': title.trim(),
            if (description != null && description.trim().isNotEmpty)
              'description': description.trim(),
            'scope': scope,
            'salonId': salonId,
            if (applicableBranchIds.isNotEmpty)
              'applicableBranchIds': applicableBranchIds,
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

  Future<OfferModel> setOwnerOfferStatus(String offerId, bool active) =>
      runApiCall(() async {
        final url = active
            ? ApiEndpoints.offersOwnerActivate(offerId)
            : ApiEndpoints.offersOwnerDeactivate(offerId);
        final res = await _client.dio.patch<dynamic>(url);
        return OfferModel.fromJson(asJsonMap(res.data));
      });

  Future<void> deleteOwnerOffer(String offerId) => runApiCall(() async {
        await _client.dio.delete<dynamic>(ApiEndpoints.offersOwnerById(offerId));
      });

  Future<OfferPerformanceModel> getOwnerOfferPerformance(String offerId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.offersOwnerPerformance(offerId));
        return OfferPerformanceModel.fromJson(asJsonMap(res.data));
      });

  Future<CheckoutQuoteModel> calculateCheckout({
    required String bookingId,
    int coinsToRedeem = 0,
    bool useWallet = false,
    PaymentMethod paymentMethod = PaymentMethod.online,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.checkoutCalculate,
          data: {
            'bookingId': bookingId,
            'coinsToRedeem': coinsToRedeem,
            'useWallet': useWallet,
            'paymentMethod': paymentMethod.apiValue,
          },
        );
        return CheckoutQuoteModel.fromJson(asJsonMap(res.data));
      });

  Future<CheckoutQuoteModel> confirmCheckout({
    required String bookingId,
    int coinsToRedeem = 0,
    bool useWallet = false,
    PaymentMethod paymentMethod = PaymentMethod.online,
    required String idempotencyKey,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.checkoutConfirm,
          data: {
            'bookingId': bookingId,
            'coinsToRedeem': coinsToRedeem,
            'useWallet': useWallet,
            'paymentMethod': paymentMethod.apiValue,
            'idempotencyKey': idempotencyKey,
          },
        );
        return CheckoutQuoteModel.fromJson(asJsonMap(res.data));
      });

  Future<void> refundOwnerBooking({
    required String branchId,
    required String bookingId,
    required String reason,
  }) =>
      runApiCall(() async {
        await _client.dio.post<dynamic>(
          ApiEndpoints.checkoutRefundOwner(branchId, bookingId),
          data: {'reason': reason.trim()},
        );
      });
}

final walletOffersRepositoryProvider = Provider<WalletOffersRepository>((ref) {
  return WalletOffersRepository(ref.watch(apiClientProvider));
});
