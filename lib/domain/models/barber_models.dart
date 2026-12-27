import 'package:kurly_saloon/domain/enums/domain_enums.dart';

class BreakSlotModel {
  const BreakSlotModel({
    required this.startTime,
    required this.endTime,
  });

  final String startTime;
  final String endTime;

  factory BreakSlotModel.fromJson(Map<String, dynamic> json) {
    return BreakSlotModel(
      startTime: (json['startTime'] ?? '13:00:00').toString(),
      endTime: (json['endTime'] ?? '14:00:00').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'startTime': startTime,
        'endTime': endTime,
      };
}

class DayScheduleModel {
  const DayScheduleModel({
    required this.dayOfWeek,
    required this.openingTime,
    required this.closingTime,
    this.breakSlots = const [],
  });

  final String dayOfWeek;
  final String openingTime;
  final String closingTime;
  final List<BreakSlotModel> breakSlots;

  factory DayScheduleModel.fromJson(Map<String, dynamic> json) {
    final rawBreaks = json['breakSlots'];
    return DayScheduleModel(
      dayOfWeek: (json['dayOfWeek'] ?? 'MONDAY').toString(),
      openingTime: (json['openingTime'] ?? '09:00:00').toString(),
      closingTime: (json['closingTime'] ?? '21:00:00').toString(),
      breakSlots: rawBreaks is List
          ? rawBreaks
              .whereType<Map>()
              .map((e) => BreakSlotModel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'dayOfWeek': dayOfWeek,
        'openingTime': openingTime,
        'closingTime': closingTime,
        'breakSlots': breakSlots.map((e) => e.toJson()).toList(),
      };
}

class BarberModel {
  const BarberModel({
    required this.barberProfileId,
    this.userId,
    this.salonId,
    required this.name,
    this.email,
    this.phone,
    this.experienceYears = 0,
    this.specializations = const [],
    this.serviceIds = const [],
    this.bio,
    this.profileImageUrl,
    this.liveStatus = BarberLiveStatusValue.offDuty,
    this.daySchedules = const [],
    this.active = true,
    this.assignmentId,
    this.branchId,
  });

  final String barberProfileId;
  final String? userId;
  final String? salonId;
  final String name;
  final String? email;
  final String? phone;
  final int experienceYears;
  final List<String> specializations;
  final List<String> serviceIds;
  final String? bio;
  final String? profileImageUrl;
  final BarberLiveStatusValue liveStatus;
  final List<DayScheduleModel> daySchedules;
  final bool active;
  final String? assignmentId;
  final String? branchId;

  factory BarberModel.fromJson(Map<String, dynamic> json) {
    final rawSpecs = json['specializations'];
    final rawServiceIds = json['serviceIds'];
    final rawSchedules = json['daySchedules'];

    return BarberModel(
      barberProfileId:
          (json['barberProfileId'] ?? json['id'] ?? '').toString(),
      userId: json['userId']?.toString(),
      salonId: json['salonId']?.toString(),
      name: (json['name'] ?? json['barberName'] ?? 'Stylist').toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      experienceYears: (json['experienceYears'] as num?)?.toInt() ?? 0,
      specializations: rawSpecs is List
          ? rawSpecs.map((e) => e.toString()).toList()
          : const [],
      serviceIds: rawServiceIds is List
          ? rawServiceIds.map((e) => e.toString()).toList()
          : const [],
      bio: json['bio']?.toString(),
      profileImageUrl: json['profileImageUrl']?.toString(),
      liveStatus: BarberLiveStatusValue.fromApi(
        (json['liveStatus'] ?? json['status'])?.toString(),
      ),
      daySchedules: rawSchedules is List
          ? rawSchedules
              .whereType<Map>()
              .map(
                (e) => DayScheduleModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
          : const [],
      active: json['active'] ?? json['isActive'] ?? true,
      assignmentId: json['assignmentId']?.toString(),
      branchId: json['branchId']?.toString(),
    );
  }
}

class BarberAvailabilityModel {
  const BarberAvailabilityModel({
    this.id,
    required this.barberProfileId,
    required this.branchId,
    this.daySchedules = const [],
  });

  final String? id;
  final String barberProfileId;
  final String branchId;
  final List<DayScheduleModel> daySchedules;

  factory BarberAvailabilityModel.fromJson(Map<String, dynamic> json) {
    final raw = json['daySchedules'];
    return BarberAvailabilityModel(
      id: json['id']?.toString(),
      barberProfileId: (json['barberProfileId'] ?? '').toString(),
      branchId: (json['branchId'] ?? '').toString(),
      daySchedules: raw is List
          ? raw
              .whereType<Map>()
              .map(
                (e) => DayScheduleModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
          : const [],
    );
  }
}

class BarberLiveStatusModel {
  const BarberLiveStatusModel({
    this.id,
    required this.barberProfileId,
    required this.branchId,
    required this.status,
    this.barberName,
  });

  final String? id;
  final String barberProfileId;
  final String branchId;
  final BarberLiveStatusValue status;
  final String? barberName;

  factory BarberLiveStatusModel.fromJson(Map<String, dynamic> json) {
    return BarberLiveStatusModel(
      id: json['id']?.toString(),
      barberProfileId: (json['barberProfileId'] ?? '').toString(),
      branchId: (json['branchId'] ?? '').toString(),
      status: BarberLiveStatusValue.fromApi(
        (json['status'] ?? json['liveStatus'])?.toString(),
      ),
      barberName: json['barberName']?.toString(),
    );
  }
}
