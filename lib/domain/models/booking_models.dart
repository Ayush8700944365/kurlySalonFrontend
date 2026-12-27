import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';

class BookingModel {
  const BookingModel({
    required this.id,
    required this.bookingReference,
    this.salonId,
    this.salonName,
    required this.branchId,
    this.branchName,
    this.customerId,
    this.customerName,
    this.customerPhone,
    this.customerEmail,
    required this.barberProfileId,
    this.barberName,
    required this.offeringId,
    this.serviceName,
    this.servicePrice = 0.0,
    this.durationMinutes = 30,
    required this.bookingType,
    required this.status,
    this.scheduledStartAt,
    this.scheduledEndAt,
    this.queuePosition,
    this.notes,
    this.cancellationReason,
    this.rejectionReason,
    this.paymentStatus,
    this.createdAt,
  });

  final String id;
  final String bookingReference;
  final String? salonId;
  final String? salonName;
  final String branchId;
  final String? branchName;
  final String? customerId;
  final String? customerName;
  final String? customerPhone;
  final String? customerEmail;
  final String barberProfileId;
  final String? barberName;
  final String offeringId;
  final String? serviceName;
  final double servicePrice;
  final int durationMinutes;
  final BookingType bookingType;
  final BookingStatus status;
  final DateTime? scheduledStartAt;
  final DateTime? scheduledEndAt;
  final int? queuePosition;
  final String? notes;
  final String? cancellationReason;
  final String? rejectionReason;
  final PaymentStatus? paymentStatus;
  final DateTime? createdAt;

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: (json['id'] ?? json['bookingId'] ?? '').toString(),
      bookingReference: (json['bookingReference'] ?? '').toString(),
      salonId: json['salonId']?.toString(),
      salonName: json['salonName']?.toString(),
      branchId: (json['branchId'] ?? '').toString(),
      branchName: json['branchName']?.toString(),
      customerId: json['customerId']?.toString(),
      customerName: json['customerName']?.toString(),
      customerPhone: json['customerPhone']?.toString(),
      customerEmail: json['customerEmail']?.toString(),
      barberProfileId: (json['barberProfileId'] ?? '').toString(),
      barberName: json['barberName']?.toString(),
      offeringId: (json['offeringId'] ?? '').toString(),
      serviceName: json['serviceName']?.toString(),
      servicePrice: (json['servicePrice'] as num?)?.toDouble() ??
          (json['price'] as num?)?.toDouble() ??
          0.0,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 30,
      bookingType: BookingType.fromApi(json['bookingType']?.toString()),
      status: BookingStatus.fromApi(json['status']?.toString()),
      scheduledStartAt:
          DateTimeUtils.tryParseDateTime(json['scheduledStartAt']),
      scheduledEndAt: DateTimeUtils.tryParseDateTime(json['scheduledEndAt']),
      queuePosition: (json['queuePosition'] as num?)?.toInt(),
      notes: json['notes']?.toString(),
      cancellationReason: json['cancellationReason']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      paymentStatus: json['paymentStatus'] != null
          ? PaymentStatus.fromApi(json['paymentStatus']?.toString())
          : null,
      createdAt: DateTimeUtils.tryParseDateTime(json['createdAt']),
    );
  }
}

class TimeSlotModel {
  const TimeSlotModel({
    required this.startTime,
    required this.endTime,
    this.available = true,
  });

  final String startTime;
  final String endTime;
  final bool available;

  factory TimeSlotModel.fromJson(Map<String, dynamic> json) {
    return TimeSlotModel(
      startTime: (json['startTime'] ?? '').toString(),
      endTime: (json['endTime'] ?? '').toString(),
      available: json['available'] ?? true,
    );
  }
}

class AvailableSlotsResponse {
  const AvailableSlotsResponse({
    required this.branchId,
    required this.barberProfileId,
    required this.offeringId,
    required this.date,
    this.slots = const [],
  });

  final String branchId;
  final String barberProfileId;
  final String offeringId;
  final String date;
  final List<TimeSlotModel> slots;

  factory AvailableSlotsResponse.fromJson(Map<String, dynamic> json) {
    final rawSlots =
        json['slots'] ?? json['availableSlots'] ?? json['timeSlots'];
    final parsedSlots = <TimeSlotModel>[];
    if (rawSlots is List) {
      for (final item in rawSlots) {
        if (item is Map) {
          parsedSlots
              .add(TimeSlotModel.fromJson(Map<String, dynamic>.from(item)));
        } else if (item is String) {
          parsedSlots.add(TimeSlotModel(startTime: item, endTime: item));
        }
      }
    }
    return AvailableSlotsResponse(
      branchId: (json['branchId'] ?? '').toString(),
      barberProfileId: (json['barberProfileId'] ?? '').toString(),
      offeringId: (json['offeringId'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      slots: parsedSlots,
    );
  }
}

class BarberQueueSummary {
  const BarberQueueSummary({
    required this.barberProfileId,
    required this.barberName,
    required this.liveStatus,
    this.waitingCount = 0,
    this.inProgressCount = 0,
    this.estimatedWaitMinutes = 0,
  });

  final String barberProfileId;
  final String barberName;
  final BarberLiveStatusValue liveStatus;
  final int waitingCount;
  final int inProgressCount;
  final int estimatedWaitMinutes;

  factory BarberQueueSummary.fromJson(Map<String, dynamic> json) {
    return BarberQueueSummary(
      barberProfileId: (json['barberProfileId'] ?? '').toString(),
      barberName: (json['barberName'] ?? json['name'] ?? 'Barber').toString(),
      liveStatus: BarberLiveStatusValue.fromApi(
        (json['liveStatus'] ?? json['status'])?.toString(),
      ),
      waitingCount: (json['waitingCount'] as num?)?.toInt() ?? 0,
      inProgressCount: (json['inProgressCount'] as num?)?.toInt() ?? 0,
      estimatedWaitMinutes:
          (json['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
    );
  }
}

class PublicBranchQueueResponse {
  const PublicBranchQueueResponse({
    required this.branchId,
    required this.branchName,
    this.isOpen = false,
    this.totalWaiting = 0,
    this.inProgressCount = 0,
    this.barberQueues = const [],
  });

  final String branchId;
  final String branchName;
  final bool isOpen;
  final int totalWaiting;
  final int inProgressCount;
  final List<BarberQueueSummary> barberQueues;

  factory PublicBranchQueueResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['barberQueues'];
    return PublicBranchQueueResponse(
      branchId: (json['branchId'] ?? '').toString(),
      branchName: (json['branchName'] ?? '').toString(),
      isOpen: json['isOpen'] == true || json['open'] == true,
      totalWaiting: (json['totalWaiting'] as num?)?.toInt() ?? 0,
      inProgressCount: (json['inProgressCount'] as num?)?.toInt() ?? 0,
      barberQueues: raw is List
          ? raw
              .whereType<Map>()
              .map(
                (e) => BarberQueueSummary.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
          : const [],
    );
  }
}

class CustomerQueueStatusResponse {
  const CustomerQueueStatusResponse({
    required this.bookingId,
    required this.bookingReference,
    required this.status,
    this.queuePosition,
    this.aheadCount = 0,
    this.estimatedWaitMinutes = 0,
    this.barberLiveStatus = BarberLiveStatusValue.offDuty,
  });

  final String bookingId;
  final String bookingReference;
  final BookingStatus status;
  final int? queuePosition;
  final int aheadCount;
  final int estimatedWaitMinutes;
  final BarberLiveStatusValue barberLiveStatus;

  factory CustomerQueueStatusResponse.fromJson(Map<String, dynamic> json) {
    return CustomerQueueStatusResponse(
      bookingId: (json['bookingId'] ?? '').toString(),
      bookingReference: (json['bookingReference'] ?? '').toString(),
      status: BookingStatus.fromApi(json['status']?.toString()),
      queuePosition: (json['queuePosition'] as num?)?.toInt(),
      aheadCount: (json['aheadCount'] as num?)?.toInt() ?? 0,
      estimatedWaitMinutes:
          (json['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
      barberLiveStatus: BarberLiveStatusValue.fromApi(
        json['barberLiveStatus']?.toString(),
      ),
    );
  }
}
