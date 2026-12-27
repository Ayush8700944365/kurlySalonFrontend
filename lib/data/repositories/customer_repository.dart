import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/errors/api_exception.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/models/customer_models.dart';

class CustomerRepository {
  CustomerRepository(this._client);

  final ApiClient _client;

  /// Audit Finding #4: `GET /api/customers/profile` returns 404 until the
  /// customer submits `PUT /api/customers/profile` for the first time.
  /// Returns `null` cleanly on 404 instead of throwing an error toast.
  Future<CustomerProfileModel?> getProfile() async {
    try {
      return await runApiCall(() async {
        final res =
            await _client.dio.get<dynamic>(ApiEndpoints.customerProfile);
        return CustomerProfileModel.fromJson(asJsonMap(res.data));
      });
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }

  Future<CustomerProfileModel> upsertProfile(CustomerProfileModel profile) =>
      runApiCall(() async {
        final res = await _client.dio.put<dynamic>(
          ApiEndpoints.customerProfile,
          data: profile.toUpsertJson(),
        );
        return CustomerProfileModel.fromJson(asJsonMap(res.data));
      });
}

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepository(ref.watch(apiClientProvider));
});
