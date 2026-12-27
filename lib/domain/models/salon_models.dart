import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';

class SalonModel {
  const SalonModel({
    required this.id,
    required this.name,
    this.description,
    this.phone,
    this.email,
    this.address,
    this.city,
    this.state,
    this.pincode,
    this.latitude,
    this.longitude,
    this.openingTime,
    this.closingTime,
    this.status = SalonStatus.approved,
    this.isOpen = false,
    this.rating = 0.0,
    this.totalReviews = 0,
    this.distanceKm,
    this.travelMinutes,
    this.estimatedWaitMinutes,
    this.activeQueueCount,
    this.startingPrice,
    this.ownerId,
    this.imageUrl,
    this.createdAt,
  });

  final String id;
  final String name;
  final String? description;
  final String? phone;
  final String? email;
  final String? address;
  final String? city;
  final String? state;
  final String? pincode;
  final double? latitude;
  final double? longitude;
  final String? openingTime;
  final String? closingTime;
  final SalonStatus status;
  final bool isOpen;
  final double rating;
  final int totalReviews;
  final double? distanceKm;
  final int? travelMinutes;
  final int? estimatedWaitMinutes;
  final int? activeQueueCount;
  final double? startingPrice;
  final String? ownerId;
  final String? imageUrl;
  final DateTime? createdAt;

  factory SalonModel.fromJson(Map<String, dynamic> json) {
    return SalonModel(
      id: (json['id'] ?? json['salonId'] ?? '').toString(),
      name: (json['name'] ?? json['salonName'] ?? '').toString(),
      description: json['description']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      pincode: json['pincode']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      openingTime: json['openingTime']?.toString(),
      closingTime: json['closingTime']?.toString(),
      status: SalonStatus.fromApi(json['status']?.toString()),
      isOpen: json['isOpen'] == true || json['open'] == true,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      totalReviews: (json['totalReviews'] as num?)?.toInt() ?? 0,
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      travelMinutes: (json['estimatedTravelMinutes'] as num?)?.toInt() ??
          (json['travelMinutes'] as num?)?.toInt(),
      estimatedWaitMinutes: (json['estimatedWaitMinutes'] as num?)?.toInt() ??
          (json['queueWaitMinutes'] as num?)?.toInt(),
      activeQueueCount: (json['activeQueueCount'] as num?)?.toInt() ??
          (json['totalWaiting'] as num?)?.toInt(),
      startingPrice: (json['startingPrice'] as num?)?.toDouble(),
      ownerId: json['ownerId']?.toString(),
      imageUrl: json['imageUrl']?.toString(),
      createdAt: DateTimeUtils.tryParseDateTime(json['createdAt']),
    );
  }
}

class BranchModel {
  const BranchModel({
    required this.id,
    required this.salonId,
    required this.branchName,
    this.phone,
    this.email,
    this.address,
    this.city,
    this.state,
    this.pincode,
    this.latitude,
    this.longitude,
    this.openingTime,
    this.closingTime,
    this.isActive = true,
    this.isOpen = false,
  });

  final String id;
  final String salonId;
  final String branchName;
  final String? phone;
  final String? email;
  final String? address;
  final String? city;
  final String? state;
  final String? pincode;
  final double? latitude;
  final double? longitude;
  final String? openingTime;
  final String? closingTime;
  final bool isActive;
  final bool isOpen;

  factory BranchModel.fromJson(Map<String, dynamic> json) {
    return BranchModel(
      id: (json['id'] ?? json['branchId'] ?? '').toString(),
      salonId: (json['salonId'] ?? '').toString(),
      branchName: (json['branchName'] ?? json['name'] ?? 'Main Branch').toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      pincode: json['pincode']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      openingTime: json['openingTime']?.toString(),
      closingTime: json['closingTime']?.toString(),
      isActive: json['isActive'] ?? json['active'] ?? true,
      isOpen: json['isOpen'] == true || json['open'] == true,
    );
  }
}
