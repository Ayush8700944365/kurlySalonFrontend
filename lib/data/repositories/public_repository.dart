import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/constants/app_constants.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/booking_models.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';
import 'package:kurly_saloon/domain/models/payment_review_models.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';
import 'package:kurly_saloon/domain/models/service_models.dart';

class PublicRepository {
  PublicRepository(this._client);

  final ApiClient _client;

  Future<List<SalonModel>> getPublicSalons({
    String? city,
    bool? isOpen,
    String status = 'APPROVED',
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.publicSalons,
          queryParameters: {
            if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
            'isOpen': ?isOpen,
            'status': status,
          },
        );
        return parseJsonList(res.data, SalonModel.fromJson);
      });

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
    int size = AppConstants.defaultPageSize,
  }) =>
      runApiCall(() async {
        final hasBothCoords = lat != null && lng != null;
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.publicSalonsSearch,
          queryParameters: {
            if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
            if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
            'isOpen': ?isOpen,
            'status': status,
            if (minRating != null && minRating > 0) 'minRating': minRating,
            if (hasBothCoords) 'lat': lat,
            if (hasBothCoords) 'lng': lng,
            if (hasBothCoords && radiusKm != null) 'radiusKm': radiusKm,
            if (sortBy != null &&
                sortBy.isNotEmpty &&
                (sortBy != 'distance' || hasBothCoords))
              'sortBy': sortBy,
            'page': page,
            'size': size.clamp(1, AppConstants.maxPageSize),
          },
        );
        return parsePagedJson(res.data, SalonModel.fromJson);
      });

  Future<List<BranchModel>> getSalonBranches(String salonId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.publicSalonBranches(salonId));
        return parseJsonList(res.data, BranchModel.fromJson);
      });

  Future<List<PublicBranchServiceModel>> getBranchServices(String branchId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.publicBranchServices(branchId));
        return parseJsonList(res.data, PublicBranchServiceModel.fromJson);
      });

  Future<List<BarberModel>> getBranchBarbers(
    String branchId, {
    String? offeringId,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.publicBranchBarbers(branchId),
          queryParameters: {
            if (offeringId != null && offeringId.isNotEmpty)
              'offeringId': offeringId,
          },
        );
        return parseJsonList(res.data, BarberModel.fromJson);
      });

  Future<AvailableSlotsResponse> getBranchSlots({
    required String branchId,
    required String barberProfileId,
    required String offeringId,
    required DateTime date,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.publicBranchSlots(branchId),
          queryParameters: {
            'barberProfileId': barberProfileId,
            'offeringId': offeringId,
            'date': DateTimeUtils.formatLocalDate(date),
          },
        );
        return AvailableSlotsResponse.fromJson(asJsonMap(res.data));
      });

  Future<PagedResponse<SalonModel>> getNearbySalons({
    required double latitude,
    required double longitude,
    double radiusKm = 15,
    int page = 0,
    int size = AppConstants.defaultPageSize,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.publicSalonsNearby,
          queryParameters: {
            'latitude': latitude,
            'longitude': longitude,
            'radiusKm': radiusKm,
            'page': page,
            'size': size.clamp(1, AppConstants.maxPageSize),
          },
        );
        return parsePagedJson(res.data, SalonModel.fromJson);
      });

  Future<PublicBranchQueueResponse> getBranchQueue(String branchId) async {
    try {
      return await runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.smartQueueBranch(branchId));
        return PublicBranchQueueResponse.fromJson(asJsonMap(res.data));
      });
    } on ApiException catch (e) {
      if (!e.isNotFound) rethrow;
      return runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.publicBranchQueue(branchId));
        return PublicBranchQueueResponse.fromJson(asJsonMap(res.data));
      });
    }
  }

  Future<List<ReviewModel>> getSalonReviews(String salonId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.publicSalonReviews(salonId));
        return parseJsonList(res.data, ReviewModel.fromJson);
      });

  Future<List<ReviewModel>> getBranchReviews(String branchId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.publicBranchReviews(branchId));
        return parseJsonList(res.data, ReviewModel.fromJson);
      });
}

final publicRepositoryProvider = Provider<PublicRepository>((ref) {
  return PublicRepository(ref.watch(apiClientProvider));
});
