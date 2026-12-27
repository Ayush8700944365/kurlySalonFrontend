import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/models/barber_models.dart';
import 'package:kurly_saloon/domain/models/service_models.dart';

class OwnerCatalogBarberRepository {
  OwnerCatalogBarberRepository(this._client);

  final ApiClient _client;

  // Master Salon Services
  Future<List<SalonServiceModel>> getMasterServices(String salonId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.salonServices(salonId));
        return parseJsonList(res.data, SalonServiceModel.fromJson);
      });

  Future<SalonServiceModel> createMasterService(
    String salonId, {
    required String serviceName,
    required String category,
    String? description,
    required double defaultPrice,
    required int defaultDurationMinutes,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.salonServices(salonId),
          data: {
            'serviceName': serviceName.trim(),
            'category': category.trim(),
            if (description != null && description.trim().isNotEmpty)
              'description': description.trim(),
            'defaultPrice': defaultPrice,
            'defaultDurationMinutes': defaultDurationMinutes,
          },
        );
        return SalonServiceModel.fromJson(asJsonMap(res.data));
      });

  Future<SalonServiceModel> updateMasterService(
    String serviceId, {
    required String serviceName,
    required String category,
    String? description,
    required double defaultPrice,
    required int defaultDurationMinutes,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.put<dynamic>(
          ApiEndpoints.serviceById(serviceId),
          data: {
            'serviceName': serviceName.trim(),
            'category': category.trim(),
            if (description != null && description.trim().isNotEmpty)
              'description': description.trim(),
            'defaultPrice': defaultPrice,
            'defaultDurationMinutes': defaultDurationMinutes,
          },
        );
        return SalonServiceModel.fromJson(asJsonMap(res.data));
      });

  Future<SalonServiceModel> setMasterServiceStatus(
    String serviceId,
    bool isActive,
  ) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.serviceStatus(serviceId),
          queryParameters: {'isActive': isActive},
        );
        return SalonServiceModel.fromJson(asJsonMap(res.data));
      });

  Future<void> deleteMasterService(String serviceId) => runApiCall(() async {
        await _client.dio.delete<dynamic>(ApiEndpoints.serviceById(serviceId));
      });

  // Branch Service Offerings
  Future<List<PublicBranchServiceModel>> getBranchOfferings(String branchId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.branchServices(branchId));
        return parseJsonList(res.data, PublicBranchServiceModel.fromJson);
      });

  Future<PublicBranchServiceModel> assignServiceToBranch({
    required String branchId,
    required String serviceId,
    required double price,
    required int durationMinutes,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.assignServiceToBranch(branchId, serviceId),
          data: {
            'price': price,
            'durationMinutes': durationMinutes,
          },
        );
        return PublicBranchServiceModel.fromJson(asJsonMap(res.data));
      });

  Future<PublicBranchServiceModel> updateBranchOffering(
    String offeringId, {
    required double price,
    required int durationMinutes,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.put<dynamic>(
          ApiEndpoints.branchServiceById(offeringId),
          data: {
            'price': price,
            'durationMinutes': durationMinutes,
          },
        );
        return PublicBranchServiceModel.fromJson(asJsonMap(res.data));
      });

  Future<PublicBranchServiceModel> setBranchOfferingAvailability(
    String offeringId,
    bool isAvailable,
  ) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.branchServiceAvailability(offeringId),
          data: {'isAvailable': isAvailable},
        );
        return PublicBranchServiceModel.fromJson(asJsonMap(res.data));
      });

  Future<void> deleteBranchOffering(String offeringId) => runApiCall(() async {
        await _client.dio
            .delete<dynamic>(ApiEndpoints.branchServiceById(offeringId));
      });

  // Barbers
  Future<List<BarberModel>> getSalonBarbers(String salonId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.barbersBySalon(salonId));
        return parseJsonList(res.data, BarberModel.fromJson);
      });

  Future<BarberModel> createBarber(
    String salonId, {
    required String name,
    required String email,
    required String phone,
    required String password,
    required int experienceYears,
    required List<String> specializations,
    List<String>? serviceIds,
    String? bio,
    String? profileImageUrl,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.barbersBySalon(salonId),
          data: {
            'name': name.trim(),
            'email': email.trim(),
            'phone': phone.trim(),
            'password': password,
            'experienceYears': experienceYears,
            'specializations': specializations,
            if (serviceIds != null && serviceIds.isNotEmpty)
              'serviceIds': serviceIds,
            if (bio != null && bio.trim().isNotEmpty) 'bio': bio.trim(),
            if (profileImageUrl != null && profileImageUrl.trim().isNotEmpty)
              'profileImageUrl': profileImageUrl.trim(),
          },
        );
        return BarberModel.fromJson(asJsonMap(res.data));
      });

  Future<BarberModel> updateBarber(
    String barberProfileId, {
    required int experienceYears,
    required List<String> specializations,
    List<String>? serviceIds,
    String? bio,
    String? profileImageUrl,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.put<dynamic>(
          ApiEndpoints.barberById(barberProfileId),
          data: {
            'experienceYears': experienceYears,
            'specializations': specializations,
            'serviceIds': ?serviceIds,
            if (bio != null) 'bio': bio.trim(),
            if (profileImageUrl != null)
              'profileImageUrl': profileImageUrl.trim(),
          },
        );
        return BarberModel.fromJson(asJsonMap(res.data));
      });

  Future<BarberModel> setBarberStatus(String barberProfileId, bool active) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.barberStatus(barberProfileId),
          queryParameters: {'status': active},
        );
        return BarberModel.fromJson(asJsonMap(res.data));
      });

  // Barber Assignments & Schedules
  Future<void> assignBarberToBranch({
    required String barberProfileId,
    required String branchId,
  }) =>
      runApiCall(() async {
        await _client.dio.post<dynamic>(
          ApiEndpoints.assignBarberToBranch(barberProfileId, branchId),
        );
      });

  Future<List<BarberModel>> getBranchBarbers(String branchId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.branchBarberAssignments(branchId));
        return parseJsonList(res.data, BarberModel.fromJson);
      });

  Future<void> setAssignmentStatus(String assignmentId, bool isActive) =>
      runApiCall(() async {
        await _client.dio.patch<dynamic>(
          ApiEndpoints.barberAssignmentStatus(assignmentId),
          data: {'isActive': isActive},
        );
      });

  Future<BarberAvailabilityModel> upsertAvailability({
    required String barberProfileId,
    required String branchId,
    required List<DayScheduleModel> daySchedules,
    required bool isUpdate,
  }) =>
      runApiCall(() async {
        final path = ApiEndpoints.barberAvailabilityForBranch(
          barberProfileId,
          branchId,
        );
        final payload = {
          'daySchedules': daySchedules.map((e) => e.toJson()).toList(),
        };
        final res = isUpdate
            ? await _client.dio.put<dynamic>(path, data: payload)
            : await _client.dio.post<dynamic>(path, data: payload);
        return BarberAvailabilityModel.fromJson(asJsonMap(res.data));
      });

  Future<List<BarberAvailabilityModel>> getBarberAvailability(
    String barberProfileId,
  ) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.barberAvailabilityByBarber(barberProfileId),
        );
        return parseJsonList(res.data, BarberAvailabilityModel.fromJson);
      });

  Future<List<BarberAvailabilityModel>> getBranchAvailability(
    String branchId,
  ) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.barberAvailabilityByBranch(branchId));
        return parseJsonList(res.data, BarberAvailabilityModel.fromJson);
      });
}

final ownerCatalogBarberRepositoryProvider =
    Provider<OwnerCatalogBarberRepository>((ref) {
  return OwnerCatalogBarberRepository(ref.watch(apiClientProvider));
});
