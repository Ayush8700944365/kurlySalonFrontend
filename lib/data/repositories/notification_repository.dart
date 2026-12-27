import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/core/constants/api_endpoints.dart';
import 'package:kurly_saloon/core/constants/app_constants.dart';
import 'package:kurly_saloon/core/network/dio_client.dart';
import 'package:kurly_saloon/data/repositories/repo_helpers.dart';
import 'package:kurly_saloon/domain/models/notification_models.dart';
import 'package:kurly_saloon/domain/models/paged_response.dart';
import 'package:kurly_saloon/domain/models/service_session_models.dart';

class NotificationRepository {
  NotificationRepository(this._client);

  final ApiClient _client;

  Future<List<NotificationModel>> getAll() => runApiCall(() async {
        final res = await _client.dio.get<dynamic>(ApiEndpoints.notifications);
        return parseJsonList(res.data, NotificationModel.fromJson);
      });

  Future<PagedResponse<NotificationModel>> getPaged({
    int page = 0,
    int size = AppConstants.defaultPageSize,
  }) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.notificationsPaged,
          queryParameters: {'page': page, 'size': size},
        );
        return parsePagedJson(res.data, NotificationModel.fromJson);
      });

  Future<int> getUnreadCount() => runApiCall(() async {
        final res = await _client.dio
            .get<dynamic>(ApiEndpoints.notificationsUnreadCount);
        final map = asJsonMap(res.data);
        return (map['unreadCount'] as num?)?.toInt() ?? 0;
      });

  Future<NotificationModel> markRead(String notificationId) =>
      runApiCall(() async {
        final res = await _client.dio
            .patch<dynamic>(ApiEndpoints.notificationMarkRead(notificationId));
        return NotificationModel.fromJson(asJsonMap(res.data));
      });

  Future<int> markAllRead() => runApiCall(() async {
        final res = await _client.dio
            .patch<dynamic>(ApiEndpoints.notificationsReadAll);
        final map = asJsonMap(res.data);
        return (map['markedRead'] as num?)?.toInt() ?? 0;
      });

  Future<RemoteNotificationPrefsModel> getPreferences() => runApiCall(() async {
        final res =
            await _client.dio.get<dynamic>(ApiEndpoints.notificationPreferences);
        return RemoteNotificationPrefsModel.fromJson(asJsonMap(res.data));
      });

  Future<RemoteNotificationPrefsModel> updatePreferences(
    RemoteNotificationPrefsModel prefs,
  ) =>
      runApiCall(() async {
        final res = await _client.dio.put<dynamic>(
          ApiEndpoints.notificationPreferences,
          data: prefs.toJson(),
        );
        return RemoteNotificationPrefsModel.fromJson(asJsonMap(res.data));
      });

  Future<void> registerDeviceToken(String deviceToken) => runApiCall(() async {
        await _client.dio.post<dynamic>(
          ApiEndpoints.notificationDeviceToken,
          data: {'deviceToken': deviceToken},
        );
      });

  Future<void> removeDeviceToken(String deviceToken) => runApiCall(() async {
        await _client.dio.delete<dynamic>(
          ApiEndpoints.notificationDeviceToken,
          data: {'deviceToken': deviceToken},
        );
      });

  Future<List<ScheduledReminderModel>> getScheduledBookingReminders(
    String bookingId,
  ) =>
      runApiCall(() async {
        final res = await _client.dio.get<dynamic>(
          ApiEndpoints.notificationScheduledBooking(bookingId),
        );
        return parseFlexList(res.data, ScheduledReminderModel.fromJson);
      });
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(apiClientProvider));
});
