import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/constants/app_constants.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/analytics_models.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';
import 'package:kurly_saloon/domain/models/payment_review_models.dart';

class OwnerOperationsRepository {
  OwnerOperationsRepository(this._client);

  final ApiClient _client;

  Future<BookingModel> createWalkInBooking({
    required String branchId,
    required String barberProfileId,
    required String offeringId,
    String? customerEmail,
    String? customerName,
    String? customerPhone,
    DateTime? scheduledStartAt,
    bool autoCheckIn = true,
    String? notes,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.ownerWalkIn(branchId),
          data: {
            'barberProfileId': barberProfileId,
            'offeringId': offeringId,
            if (customerEmail != null && customerEmail.trim().isNotEmpty)
              'customerEmail': customerEmail.trim(),
            if (customerName != null && customerName.trim().isNotEmpty)
              'customerName': customerName.trim(),
            if (customerPhone != null && customerPhone.trim().isNotEmpty)
              'customerPhone': customerPhone.trim(),
            if (scheduledStartAt != null)
              'scheduledStartAt':
                  DateTimeUtils.formatLocalDateTime(scheduledStartAt),
            'autoCheckIn': autoCheckIn,
            if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          },
        );
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<List<BookingModel>> getPendingBookings(String branchId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.ownerBranchPendingBookings(branchId));
        return parseJsonList(res.data, BookingModel.fromJson);
      });

  Future<PagedResponse<BookingModel>> getBranchBookingsPaged(
    String branchId, {
    BookingStatus? status,
    int page = 0,
    int size = AppConstants.defaultPageSize,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.ownerBranchBookingsPaged(branchId),
          queryParameters: {
            if (status != null) 'status': status.apiValue,
            'page': page,
            'size': size,
          },
        );
        return parsePagedJson(res.data, BookingModel.fromJson);
      });

  Future<BookingModel> approveBooking(String branchId, String bookingId) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.ownerApproveBooking(branchId, bookingId),
        );
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<BookingModel> rejectBooking(
    String branchId,
    String bookingId,
    String reason,
  ) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.ownerRejectBooking(branchId, bookingId),
          data: {'reason': reason.trim()},
        );
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<BookingModel> startBooking(String branchId, String bookingId) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.ownerStartBooking(branchId, bookingId),
        );
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<BookingModel> completeBooking(String branchId, String bookingId) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.ownerCompleteBooking(branchId, bookingId),
        );
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<BookingModel> noShowBooking(String branchId, String bookingId) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.ownerNoShowBooking(branchId, bookingId),
        );
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<List<PaymentModel>> getBranchPayments(String branchId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.ownerBranchPayments(branchId));
        return parseJsonList(res.data, PaymentModel.fromJson);
      });

  Future<PaymentModel> collectPayment(
    String branchId,
    String bookingId, {
    PaymentMethod method = PaymentMethod.cash,
    String? providerReference,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.ownerCollectPayment(branchId, bookingId),
          data: {
            'paymentMethod': method.apiValue,
            if (providerReference != null &&
                providerReference.trim().isNotEmpty)
              'providerReference': providerReference.trim(),
          },
        );
        return PaymentModel.fromJson(asJsonMap(res.data));
      });

  Future<PaymentModel> refundPayment(String branchId, String bookingId) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.ownerRefundPayment(branchId, bookingId),
        );
        return PaymentModel.fromJson(asJsonMap(res.data));
      });

  Future<AnalyticsSummaryModel> getOwnerSummary({
    DateTime? from,
    DateTime? to,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.ownerAnalyticsSummary,
          queryParameters: {
            if (from != null) 'from': DateTimeUtils.formatLocalDate(from),
            if (to != null) 'to': DateTimeUtils.formatLocalDate(to),
          },
        );
        return AnalyticsSummaryModel.fromJson(asJsonMap(res.data));
      });

  Future<AnalyticsSummaryModel> getBranchAnalytics(
    String branchId, {
    DateTime? from,
    DateTime? to,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.ownerBranchAnalytics(branchId),
          queryParameters: {
            if (from != null) 'from': DateTimeUtils.formatLocalDate(from),
            if (to != null) 'to': DateTimeUtils.formatLocalDate(to),
          },
        );
        return AnalyticsSummaryModel.fromJson(asJsonMap(res.data));
      });
}

final ownerOperationsRepositoryProvider =
    Provider<OwnerOperationsRepository>((ref) {
  return OwnerOperationsRepository(ref.watch(apiClientProvider));
});
