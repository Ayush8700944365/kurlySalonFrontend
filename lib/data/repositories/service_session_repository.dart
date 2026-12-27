import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/models/service_session_models.dart';

class ServiceSessionRepository {
  ServiceSessionRepository(this._client);

  final ApiClient _client;

  Future<ServiceSessionModel> barberGenerateQr(String bookingId) =>
      runApiCall(() async {
        final res = await _client.dio
            .post<dynamic>(ApiEndpoints.barberSessionQr(bookingId));
        return ServiceSessionModel.fromJson(asJsonMap(res.data));
      });

  Future<ServiceSessionModel> barberGetQrStatus(String sessionId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.barberSessionQrStatus(sessionId));
        return ServiceSessionModel.fromJson(asJsonMap(res.data));
      });

  Future<ServiceSessionModel> barberRegenerateQr(String sessionId) =>
      runApiCall(() async {
        final res = await _client.dio
            .post<dynamic>(ApiEndpoints.barberSessionRegenerateQr(sessionId));
        return ServiceSessionModel.fromJson(asJsonMap(res.data));
      });

  Future<List<ServiceSessionModel>> barberGetActiveSessions() =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.barberActiveSessions);
        return parseJsonList(res.data, ServiceSessionModel.fromJson);
      });

  Future<ServiceSessionModel> barberUpdateProgress({
    required String sessionId,
    required int progressPercentage,
    String? currentStepNote,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.patch<dynamic>(
          ApiEndpoints.barberSessionProgress(sessionId),
          data: {
            'progressPercentage': progressPercentage,
            if (currentStepNote != null && currentStepNote.trim().isNotEmpty)
              'currentStepNote': currentStepNote.trim(),
          },
        );
        return ServiceSessionModel.fromJson(asJsonMap(res.data));
      });

  Future<ServiceSessionModel> barberCompleteSession(String sessionId) =>
      runApiCall(() async {
        final res = await _client.dio
            .post<dynamic>(ApiEndpoints.barberSessionComplete(sessionId));
        return ServiceSessionModel.fromJson(asJsonMap(res.data));
      });

  Future<ServiceSessionModel> customerScanQr(String qrToken) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.customerScanQr,
          data: {'qrToken': qrToken.trim()},
        );
        return ServiceSessionModel.fromJson(asJsonMap(res.data));
      });

  Future<ServiceSessionModel> customerVerifyQr(String qrToken) =>
      runApiCall(() async {
        final res = await _client.dio.post<dynamic>(
          ApiEndpoints.customerVerifyQr,
          data: {'qrToken': qrToken.trim()},
        );
        return ServiceSessionModel.fromJson(asJsonMap(res.data));
      });

  Future<ServiceSessionModel> customerActivateSession(String sessionId) =>
      runApiCall(() async {
        final res = await _client.dio
            .post<dynamic>(ApiEndpoints.customerActivateSession(sessionId));
        return ServiceSessionModel.fromJson(asJsonMap(res.data));
      });

  Future<List<ServiceSessionModel>> customerGetActiveSessions() =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.customerActiveSessions);
        return parseJsonList(res.data, ServiceSessionModel.fromJson);
      });

  Future<ServiceSessionModel> customerGetSessionProgress(String sessionId) =>
      runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.customerSessionById(sessionId));
        return ServiceSessionModel.fromJson(asJsonMap(res.data));
      });
}

final serviceSessionRepositoryProvider =
    Provider<ServiceSessionRepository>((ref) {
  return ServiceSessionRepository(ref.watch(apiClientProvider));
});
