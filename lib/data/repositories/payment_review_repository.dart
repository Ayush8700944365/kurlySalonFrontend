import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/payment_review_models.dart';

class PaymentReviewRepository {
  PaymentReviewRepository(this._client);

  final ApiClient _client;

  Future<PaymentModel> initiatePayment({
    required String bookingId,
    required PaymentMethod method,
    String? providerReference,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.payments,
          data: {
            'bookingId': bookingId,
            'paymentMethod': method.apiValue,
            if (providerReference != null &&
                providerReference.trim().isNotEmpty)
              'providerReference': providerReference.trim(),
          },
        );
        return PaymentModel.fromJson(asJsonMap(res.data));
      });

  Future<PaymentModel> confirmDigitalPayment({
    required String paymentId,
    required String providerReference,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.confirmPayment(paymentId),
          data: {'providerReference': providerReference.trim()},
        );
        return PaymentModel.fromJson(asJsonMap(res.data));
      });

  Future<List<PaymentModel>> getMyPayments() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.myPayments);
        return parseJsonList(res.data, PaymentModel.fromJson);
      });

  Future<PaymentModel?> getPaymentForBooking(String bookingId) async {
    try {
      return await runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.paymentByBooking(bookingId));
        return PaymentModel.fromJson(asJsonMap(res.data));
      });
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }

  Future<ReviewModel> submitReview({
    required String bookingId,
    required int rating,
    String? comment,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.reviews,
          data: {
            'bookingId': bookingId,
            'rating': rating,
            if (comment != null && comment.trim().isNotEmpty)
              'comment': comment.trim(),
          },
        );
        return ReviewModel.fromJson(asJsonMap(res.data));
      });

  Future<List<ReviewModel>> getMyReviews() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.myReviews);
        return parseJsonList(res.data, ReviewModel.fromJson);
      });
}

final paymentReviewRepositoryProvider =
    Provider<PaymentReviewRepository>((ref) {
  return PaymentReviewRepository(ref.watch(apiClientProvider));
});
