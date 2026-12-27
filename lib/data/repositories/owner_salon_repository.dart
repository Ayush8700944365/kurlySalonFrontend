import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/models/salon_models.dart';

class OwnerSalonRepository {
  OwnerSalonRepository(this._client);

  final ApiClient _client;

  Future<List<SalonModel>> getMySalons() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.mySalons);
        return parseJsonList(res.data, SalonModel.fromJson);
      });

  Future<SalonModel> getSalonById(String salonId) => runApiCall(() async {
        final res =
            await _client.dio.get<dynamic>(ApiEndpoints.salonById(salonId));
        return SalonModel.fromJson(asJsonMap(res.data));
      });

  Future<SalonModel> createSalon({
    required String name,
    String? description,
    required String phone,
    required String email,
    required String address,
    required String city,
    required String state,
    required String pincode,
    double? latitude,
    double? longitude,
    required String openingTime,
    required String closingTime,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.salons,
          data: {
            'name': name.trim(),
            if (description != null && description.trim().isNotEmpty)
              'description': description.trim(),
            'phone': phone.trim(),
            'email': email.trim(),
            'address': address.trim(),
            'city': city.trim(),
            'state': state.trim(),
            'pincode': pincode.trim(),
            'latitude': ?latitude,
            'longitude': ?longitude,
            'openingTime': DateTimeUtils.normalizeToLocalTime(openingTime),
            'closingTime': DateTimeUtils.normalizeToLocalTime(closingTime),
          },
        );
        return SalonModel.fromJson(asJsonMap(res.data));
      });

  Future<SalonModel> updateSalon(
    String salonId, {
    String? name,
    String? description,
    String? phone,
    String? email,
    String? address,
    String? city,
    String? state,
    String? pincode,
    double? latitude,
    double? longitude,
    String? openingTime,
    String? closingTime,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.put<dynamic>(
          ApiEndpoints.salonById(salonId),
          data: {
            if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
            if (description != null) 'description': description.trim(),
            if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
            if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
            if (address != null && address.trim().isNotEmpty)
              'address': address.trim(),
            if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
            if (state != null && state.trim().isNotEmpty) 'state': state.trim(),
            if (pincode != null && pincode.trim().isNotEmpty)
              'pincode': pincode.trim(),
            'latitude': ?latitude,
            'longitude': ?longitude,
            if (openingTime != null)
              'openingTime': DateTimeUtils.normalizeToLocalTime(openingTime),
            if (closingTime != null)
              'closingTime': DateTimeUtils.normalizeToLocalTime(closingTime),
          },
        );
        return SalonModel.fromJson(asJsonMap(res.data));
      });

  Future<void> deleteSalon(String salonId) => runApiCall(() async {
        await _client.dio.delete<dynamic>(ApiEndpoints.salonById(salonId));
      });

  Future<SalonModel> setSalonLiveStatus(String salonId, bool isOpen) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.salonLiveStatus(salonId),
          queryParameters: {'isOpen': isOpen},
        );
        return SalonModel.fromJson(asJsonMap(res.data));
      });

  Future<List<BranchModel>> getOwnerBranches() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.ownerBranches);
        return parseJsonList(res.data, BranchModel.fromJson);
      });

  Future<List<BranchModel>> getBranchesBySalon(String salonId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.branchesBySalon(salonId));
        return parseJsonList(res.data, BranchModel.fromJson);
      });

  Future<BranchModel> createBranch(
    String salonId, {
    required String branchName,
    required String phone,
    required String email,
    required String address,
    required String city,
    required String state,
    required String pincode,
    double? latitude,
    double? longitude,
    required String openingTime,
    required String closingTime,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.createBranch(salonId),
          data: {
            'branchName': branchName.trim(),
            'phone': phone.trim(),
            'email': email.trim(),
            'address': address.trim(),
            'city': city.trim(),
            'state': state.trim(),
            'pincode': pincode.trim(),
            'latitude': ?latitude,
            'longitude': ?longitude,
            'openingTime': DateTimeUtils.normalizeToBranchTime(openingTime),
            'closingTime': DateTimeUtils.normalizeToBranchTime(closingTime),
          },
        );
        return BranchModel.fromJson(asJsonMap(res.data));
      });

  Future<BranchModel> updateBranch(
    String branchId, {
    required String branchName,
    required String phone,
    required String email,
    required String address,
    required String city,
    required String state,
    required String pincode,
    double? latitude,
    double? longitude,
    required String openingTime,
    required String closingTime,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.put<dynamic>(
          ApiEndpoints.branchById(branchId),
          data: {
            'branchName': branchName.trim(),
            'phone': phone.trim(),
            'email': email.trim(),
            'address': address.trim(),
            'city': city.trim(),
            'state': state.trim(),
            'pincode': pincode.trim(),
            'latitude': ?latitude,
            'longitude': ?longitude,
            'openingTime': DateTimeUtils.normalizeToBranchTime(openingTime),
            'closingTime': DateTimeUtils.normalizeToBranchTime(closingTime),
          },
        );
        return BranchModel.fromJson(asJsonMap(res.data));
      });

  /// Audit Finding #1: `DELETE /api/branches/{branchId}` returns 200 OK with
  /// plain text `"Branch deleted successfully"`. Request ResponseType.plain so
  /// Dio does not attempt JSON parsing.
  Future<String> deleteBranch(String branchId) => runApiCall(() async {
        final res = await _client.dio.delete<String>(
          ApiEndpoints.branchById(branchId),
          options: Options(responseType: ResponseType.plain),
        );
        return (res.data ?? 'Branch deleted successfully').toString();
      });

  /// Audit Finding #3: Setting branch status resets `isOpen = false` server-side.
  Future<BranchModel> setBranchStatus(String branchId, bool active) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.branchStatus(branchId),
          queryParameters: {'status': active},
        );
        return BranchModel.fromJson(asJsonMap(res.data));
      });

  Future<BranchModel> setBranchLiveStatus(String branchId, bool isOpen) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.branchLiveStatus(branchId),
          queryParameters: {'isOpen': isOpen},
        );
        return BranchModel.fromJson(asJsonMap(res.data));
      });
}

final ownerSalonRepositoryProvider = Provider<OwnerSalonRepository>((ref) {
  return OwnerSalonRepository(ref.watch(apiClientProvider));
});
