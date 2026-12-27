import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/core/storage/token_storage.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/models/auth_models.dart';

class AuthRepository {
  AuthRepository(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> checkHealth() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.health);
        return asJsonMap(res.data);
      });

  Future<AuthSession> login({
    required String email,
    required String password,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.login,
          data: {
            'email': email.trim(),
            'password': password,
          },
        );
        return AuthSession.fromJson(asJsonMap(res.data));
      });

  Future<RegisterResponse> registerCustomer({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.register,
          data: {
            'name': name.trim(),
            'email': email.trim(),
            'phone': phone.trim(),
            'password': password,
          },
        );
        return RegisterResponse.fromJson(asJsonMap(res.data));
      });

  Future<RegisterResponse> registerSalonOwner({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.registerSalonOwner,
          data: {
            'name': name.trim(),
            'email': email.trim(),
            'phone': phone.trim(),
            'password': password,
          },
        );
        return RegisterResponse.fromJson(asJsonMap(res.data));
      });

  Future<ForgotPasswordResponse> forgotPassword(String email) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.forgotPassword,
          data: {'email': email.trim()},
        );
        return ForgotPasswordResponse.fromJson(asJsonMap(res.data));
      });

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.resetPassword,
          data: {
            'email': email.trim(),
            'otp': otp.trim(),
            'newPassword': newPassword,
          },
        );
        final map = asJsonMap(res.data);
        return (map['message'] ?? 'Password reset successfully').toString();
      });

  Future<void> logout({String? refreshToken}) => runApiCall(() async {
        await _client.dio.post<dynamic>(
          ApiEndpoints.logout,
          data: refreshToken != null && refreshToken.isNotEmpty
              ? {'refreshToken': refreshToken}
              : const <String, dynamic>{},
        );
      });

  Future<UserProfileResponse> getMe() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.me);
        return UserProfileResponse.fromJson(asJsonMap(res.data));
      });

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.changePassword,
          data: {
            'currentPassword': currentPassword,
            'newPassword': newPassword,
          },
        );
        final map = asJsonMap(res.data);
        return (map['message'] ?? 'Password changed successfully').toString();
      });
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});
