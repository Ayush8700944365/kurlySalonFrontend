import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';

class ServiceSessionModel {
  const ServiceSessionModel({
    required this.sessionId,
    required this.bookingId,
    this.bookingReference,
    this.salonId,
    this.branchId,
    this.barberProfileId,
    this.barberName,
    this.customerName,
    this.serviceName,
    this.qrToken,
    this.status = 'QR_GENERATED',
    this.progressPercentage = 0,
    this.currentStepNote,
    this.qrExpiresAt,
    this.activatedAt,
    this.completedAt,
    this.message,
  });

  final String sessionId;
  final String bookingId;
  final String? bookingReference;
  final String? salonId;
  final String? branchId;
  final String? barberProfileId;
  final String? barberName;
  final String? customerName;
  final String? serviceName;
  final String? qrToken;
  final String status;
  final int progressPercentage;
  final String? currentStepNote;
  final DateTime? qrExpiresAt;
  final DateTime? activatedAt;
  final DateTime? completedAt;
  final String? message;

  bool get isCompleted => status.toUpperCase() == 'COMPLETED';
  bool get isActive =>
      status.toUpperCase() == 'ACTIVE' ||
      status.toUpperCase() == 'IN_PROGRESS' ||
      status.toUpperCase() == 'VERIFIED';

  factory ServiceSessionModel.fromJson(Map<String, dynamic> json) {
    return ServiceSessionModel(
      sessionId: (json['sessionId'] ?? json['id'] ?? '').toString(),
      bookingId: (json['bookingId'] ?? '').toString(),
      bookingReference: json['bookingReference']?.toString(),
      salonId: json['salonId']?.toString(),
      branchId: json['branchId']?.toString(),
      barberProfileId: json['barberProfileId']?.toString(),
      barberName: json['barberName']?.toString(),
      customerName: json['customerName']?.toString(),
      serviceName: json['serviceName']?.toString(),
      qrToken: json['qrToken']?.toString(),
      status: (json['status'] ?? 'QR_GENERATED').toString(),
      progressPercentage: (json['progressPercentage'] as num?)?.toInt() ?? 0,
      currentStepNote: json['currentStepNote']?.toString(),
      qrExpiresAt: DateTimeUtils.tryParseDateTime(
        json['qrExpiresAt'] ?? json['expiresAt'],
      ),
      activatedAt: DateTimeUtils.tryParseDateTime(json['activatedAt']),
      completedAt: DateTimeUtils.tryParseDateTime(json['completedAt']),
      message: json['message']?.toString(),
    );
  }
}

class SmartQueueInfoModel {
  const SmartQueueInfoModel({
    required this.bookingId,
    required this.bookingReference,
    required this.status,
    this.queuePosition,
    this.currentServingNumber,
    this.aheadCount = 0,
    this.estimatedWaitMinutes = 0,
    this.distanceKm,
    this.travelMinutes,
    this.estimatedBarberReadyAt,
    this.suggestedLeaveAt,
    this.shouldLeaveNow = false,
    this.barberLiveStatus = BarberLiveStatusValue.offDuty,
  });

  final String bookingId;
  final String bookingReference;
  final BookingStatus status;
  final int? queuePosition;
  final int? currentServingNumber;
  final int aheadCount;
  final int estimatedWaitMinutes;
  final double? distanceKm;
  final int? travelMinutes;
  final DateTime? estimatedBarberReadyAt;
  final DateTime? suggestedLeaveAt;
  final bool shouldLeaveNow;
  final BarberLiveStatusValue barberLiveStatus;

  factory SmartQueueInfoModel.fromJson(Map<String, dynamic> json) {
    return SmartQueueInfoModel(
      bookingId: (json['bookingId'] ?? '').toString(),
      bookingReference: (json['bookingReference'] ?? '').toString(),
      status: BookingStatus.fromApi(json['status']?.toString()),
      queuePosition: (json['queuePosition'] as num?)?.toInt(),
      currentServingNumber: (json['currentServingNumber'] as num?)?.toInt(),
      aheadCount: (json['aheadCount'] as num?)?.toInt() ?? 0,
      estimatedWaitMinutes:
          (json['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      travelMinutes: (json['travelMinutes'] as num?)?.toInt() ??
          (json['estimatedTravelMinutes'] as num?)?.toInt(),
      estimatedBarberReadyAt: DateTimeUtils.tryParseDateTime(
        json['estimatedBarberReadyAt'],
      ),
      suggestedLeaveAt: DateTimeUtils.tryParseDateTime(json['suggestedLeaveAt']),
      shouldLeaveNow: json['shouldLeaveNow'] == true,
      barberLiveStatus: BarberLiveStatusValue.fromApi(
        json['barberLiveStatus']?.toString(),
      ),
    );
  }
}

class ScheduledReminderModel {
  const ScheduledReminderModel({
    required this.id,
    required this.type,
    this.title,
    this.message,
    this.scheduledFor,
    this.status = 'SCHEDULED',
    this.attemptNumber = 1,
  });

  final String id;
  final String type;
  final String? title;
  final String? message;
  final DateTime? scheduledFor;
  final String status;
  final int attemptNumber;

  factory ScheduledReminderModel.fromJson(Map<String, dynamic> json) {
    return ScheduledReminderModel(
      id: (json['id'] ?? '').toString(),
      type: (json['reminderType'] ?? json['type'] ?? 'DEPARTURE_REMINDER')
          .toString(),
      title: json['title']?.toString(),
      message: json['message']?.toString(),
      scheduledFor: DateTimeUtils.tryParseDateTime(
        json['scheduledFor'] ?? json['triggerAt'],
      ),
      status: (json['status'] ?? 'SCHEDULED').toString(),
      attemptNumber: (json['attemptNumber'] as num?)?.toInt() ?? 1,
    );
  }
}

class RemoteNotificationPrefsModel {
  const RemoteNotificationPrefsModel({
    this.pushEnabled = true,
    this.inAppEnabled = true,
    this.queueRemindersEnabled = true,
    this.departureRemindersEnabled = true,
    this.promotionalOffersEnabled = true,
  });

  final bool pushEnabled;
  final bool inAppEnabled;
  final bool queueRemindersEnabled;
  final bool departureRemindersEnabled;
  final bool promotionalOffersEnabled;

  factory RemoteNotificationPrefsModel.fromJson(Map<String, dynamic> json) {
    return RemoteNotificationPrefsModel(
      pushEnabled: json['pushEnabled'] ?? true,
      inAppEnabled: json['inAppEnabled'] ?? true,
      queueRemindersEnabled: json['queueRemindersEnabled'] ?? true,
      departureRemindersEnabled: json['departureRemindersEnabled'] ?? true,
      promotionalOffersEnabled: json['promotionalOffersEnabled'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'pushEnabled': pushEnabled,
        'inAppEnabled': inAppEnabled,
        'queueRemindersEnabled': queueRemindersEnabled,
        'departureRemindersEnabled': departureRemindersEnabled,
        'promotionalOffersEnabled': promotionalOffersEnabled,
      };
}
