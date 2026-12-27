import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/constants/app_constants.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';
import 'package:kurly_saloon/domain/models/service_session_models.dart';

class BookingRepository {
  BookingRepository(this._client);

  final ApiClient _client;

  Future<BookingModel> createBooking({
    required String branchId,
    required String barberProfileId,
    required String offeringId,
    required BookingType bookingType,
    required DateTime scheduledStartAt,
    String? notes,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.bookings,
          data: {
            'branchId': branchId,
            'barberProfileId': barberProfileId,
            'offeringId': offeringId,
            'bookingType': bookingType.apiValue,
            'scheduledStartAt':
                DateTimeUtils.formatLocalDateTime(scheduledStartAt),
            if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          },
        );
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<List<BookingModel>> getMyBookings() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.myBookings);
        return parseJsonList(res.data, BookingModel.fromJson);
      });

  Future<PagedResponse<BookingModel>> getMyBookingsPaged({
    int page = 0,
    int size = AppConstants.defaultPageSize,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.myBookingsPaged,
          queryParameters: {'page': page, 'size': size},
        );
        return parsePagedJson(res.data, BookingModel.fromJson);
      });

  Future<BookingModel> getMyBookingById(String bookingId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.myBookingById(bookingId));
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<CustomerQueueStatusResponse> getMyBookingQueue(String bookingId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.myBookingQueue(bookingId));
        return CustomerQueueStatusResponse.fromJson(asJsonMap(res.data));
      });

  Future<List<BookingModel>> getMyBookingsByStatus(BookingStatus status) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.myBookingsByStatus(status.apiValue));
        return parseJsonList(res.data, BookingModel.fromJson);
      });

  Future<BookingModel> rescheduleBooking({
    required String bookingId,
    required DateTime newScheduledStartAt,
    String? newBarberProfileId,
    String? notes,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.rescheduleBooking(bookingId),
          data: {
            'newScheduledStartAt':
                DateTimeUtils.formatLocalDateTime(newScheduledStartAt),
            if (newBarberProfileId != null && newBarberProfileId.isNotEmpty)
              'newBarberProfileId': newBarberProfileId,
            if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          },
        );
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<BookingModel> checkInBooking(String bookingId) => runApiCall(() async {
        final res = await _client.dio
            .patch<dynamic>(ApiEndpoints.checkInBooking(bookingId));
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<BookingModel> cancelBooking({
    required String bookingId,
    required String reason,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.cancelBooking(bookingId),
          data: {'cancellationReason': reason.trim()},
        );
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<SmartQueueInfoModel> getSmartBookingQueue(String bookingId) async {
    try {
      return await runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.smartQueueBooking(bookingId));
        return SmartQueueInfoModel.fromJson(asJsonMap(res.data));
      });
    } on ApiException catch (e) {
      if (!e.isNotFound) rethrow;
      final legacy = await getMyBookingQueue(bookingId);
      return SmartQueueInfoModel(
        bookingId: legacy.bookingId,
        bookingReference: legacy.bookingReference,
        status: legacy.status,
        queuePosition: legacy.queuePosition,
        aheadCount: legacy.aheadCount,
        estimatedWaitMinutes: legacy.estimatedWaitMinutes,
        barberLiveStatus: legacy.barberLiveStatus,
      );
    }
  }

  Future<SmartQueueInfoModel> calculateTravelEta({
    required double customerLatitude,
    required double customerLongitude,
    required String salonId,
    required String branchId,
    required String bookingId,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.locationEta,
          data: {
            'customerLatitude': customerLatitude,
            'customerLongitude': customerLongitude,
            'salonId': salonId,
            'branchId': branchId,
            'bookingId': bookingId,
          },
        );
        return SmartQueueInfoModel.fromJson(asJsonMap(res.data));
      });

  Future<void> publishLocationSnapshot({
    required double latitude,
    required double longitude,
    String? bookingId,
  }) =>
      runApiCall(() async {
        await _client.dio.post<dynamic>(
          ApiEndpoints.locationSnapshot,
          data: {
            'latitude': latitude,
            'longitude': longitude,
            if (bookingId != null && bookingId.isNotEmpty) 'bookingId': bookingId,
          },
        );
      });
}

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository(ref.watch(apiClientProvider));
});
