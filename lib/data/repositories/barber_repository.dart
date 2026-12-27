import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/constants/app_constants.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';

class BarberRepository {
  BarberRepository(this._client);

  final ApiClient _client;

  Future<BarberModel> getMyProfile() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.barberMe);
        return BarberModel.fromJson(asJsonMap(res.data));
      });

  Future<List<BarberAvailabilityModel>> getMyAvailability(
    String barberProfileId,
  ) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.barberAvailabilityByBarber(barberProfileId),
        );
        return parseJsonList(res.data, BarberAvailabilityModel.fromJson);
      });

  Future<BarberLiveStatusModel> checkIn(String branchId) =>
      runApiCall(() async {
        final res = await _client.dio
            .post<dynamic>(ApiEndpoints.barberCheckIn(branchId));
        return BarberLiveStatusModel.fromJson(asJsonMap(res.data));
      });

  Future<BarberLiveStatusModel> updateLiveStatus(
    String branchId,
    BarberLiveStatusValue status,
  ) =>
      runApiCall(() async {
        final res = await _client.dio.put<dynamic>(
          ApiEndpoints.barberLiveStatusUpdate(branchId),
          queryParameters: {'status': status.apiValue},
        );
        return BarberLiveStatusModel.fromJson(asJsonMap(res.data));
      });

  Future<BarberLiveStatusModel> checkOut(String branchId) =>
      runApiCall(() async {
        final res = await _client.dio
            .post<dynamic>(ApiEndpoints.barberCheckOut(branchId));
        return BarberLiveStatusModel.fromJson(asJsonMap(res.data));
      });

  Future<PagedResponse<BookingModel>> getMyBookingsPaged({
    BookingStatus? status,
    int page = 0,
    int size = AppConstants.defaultPageSize,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.barberMyBookingsPaged,
          queryParameters: {
            if (status != null) 'status': status.apiValue,
            'page': page,
            'size': size,
          },
        );
        return parsePagedJson(res.data, BookingModel.fromJson);
      });

  Future<BookingModel> startBooking(String bookingId) => runApiCall(() async {
        final res = await _client.dio
            .patch<dynamic>(ApiEndpoints.barberStartBooking(bookingId));
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<BookingModel> completeBooking(String bookingId) =>
      runApiCall(() async {
        final res = await _client.dio
            .patch<dynamic>(ApiEndpoints.barberCompleteBooking(bookingId));
        return BookingModel.fromJson(asJsonMap(res.data));
      });

  Future<BookingModel> noShowBooking(String bookingId) => runApiCall(() async {
        final res = await _client.dio
            .patch<dynamic>(ApiEndpoints.barberNoShowBooking(bookingId));
        return BookingModel.fromJson(asJsonMap(res.data));
      });
}

final barberRepositoryProvider = Provider<BarberRepository>((ref) {
  return BarberRepository(ref.watch(apiClientProvider));
});
