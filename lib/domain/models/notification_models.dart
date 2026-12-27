import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';

class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    this.isRead = false,
    this.referenceId,
    this.createdAt,
  });

  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final bool isRead;
  final String? referenceId;
  final DateTime? createdAt;

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      title: title,
      message: message,
      type: type,
      isRead: isRead ?? this.isRead,
      referenceId: referenceId,
      createdAt: createdAt,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: (json['id'] ?? json['notificationId'] ?? '').toString(),
      title: (json['title'] ?? 'Update').toString(),
      message: (json['message'] ?? json['body'] ?? '').toString(),
      type: NotificationType.fromApi(json['type']?.toString()),
      isRead: json['isRead'] == true || json['read'] == true,
      referenceId: json['referenceId']?.toString(),
      createdAt: DateTimeUtils.tryParseDateTime(json['createdAt']),
    );
  }
}
