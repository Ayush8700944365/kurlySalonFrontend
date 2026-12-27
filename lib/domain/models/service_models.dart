class SalonServiceModel {
  const SalonServiceModel({
    required this.id,
    required this.salonId,
    required this.serviceName,
    required this.category,
    this.description,
    required this.defaultPrice,
    required this.defaultDurationMinutes,
    this.isActive = true,
  });

  final String id;
  final String salonId;
  final String serviceName;
  final String category;
  final String? description;
  final double defaultPrice;
  final int defaultDurationMinutes;
  final bool isActive;

  factory SalonServiceModel.fromJson(Map<String, dynamic> json) {
    return SalonServiceModel(
      id: (json['id'] ?? json['serviceId'] ?? '').toString(),
      salonId: (json['salonId'] ?? '').toString(),
      serviceName: (json['serviceName'] ?? json['name'] ?? '').toString(),
      category: (json['category'] ?? 'General').toString(),
      description: json['description']?.toString(),
      defaultPrice: (json['defaultPrice'] as num?)?.toDouble() ?? 0.0,
      defaultDurationMinutes:
          (json['defaultDurationMinutes'] as num?)?.toInt() ?? 30,
      isActive: json['isActive'] ?? json['active'] ?? true,
    );
  }
}

class PublicBranchServiceModel {
  const PublicBranchServiceModel({
    required this.offeringId,
    required this.branchId,
    required this.salonServiceId,
    required this.serviceName,
    required this.category,
    this.description,
    required this.price,
    required this.durationMinutes,
    this.isAvailable = true,
  });

  final String offeringId;
  final String branchId;
  final String salonServiceId;
  final String serviceName;
  final String category;
  final String? description;
  final double price;
  final int durationMinutes;
  final bool isAvailable;

  factory PublicBranchServiceModel.fromJson(Map<String, dynamic> json) {
    return PublicBranchServiceModel(
      offeringId: (json['offeringId'] ?? json['id'] ?? '').toString(),
      branchId: (json['branchId'] ?? '').toString(),
      salonServiceId:
          (json['salonServiceId'] ?? json['serviceId'] ?? '').toString(),
      serviceName: (json['serviceName'] ?? json['name'] ?? '').toString(),
      category: (json['category'] ?? 'Styling').toString(),
      description: json['description']?.toString(),
      price: (json['price'] as num?)?.toDouble() ??
          (json['defaultPrice'] as num?)?.toDouble() ??
          0.0,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ??
          (json['defaultDurationMinutes'] as num?)?.toInt() ??
          30,
      isAvailable: json['isAvailable'] ?? json['available'] ?? true,
    );
  }
}
