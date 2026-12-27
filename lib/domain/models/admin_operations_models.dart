import 'package:kurly_saloon/core/utils/date_time_utils.dart';

class AdminHealthModel {
  const AdminHealthModel({
    required this.status,
    this.database,
    this.components = const {},
    this.raw = const {},
  });

  final String status;
  final String? database;
  final Map<String, String> components;
  final Map<String, dynamic> raw;

  bool get isUp => status.toUpperCase() == 'UP';

  factory AdminHealthModel.fromJson(Map<String, dynamic> json) {
    final compMap = <String, String>{};
    final rawComponents = json['components'];
    if (rawComponents is Map) {
      for (final e in rawComponents.entries) {
        final v = e.value;
        if (v is Map && v['status'] != null) {
          compMap[e.key.toString()] = v['status'].toString();
        } else {
          compMap[e.key.toString()] = v.toString();
        }
      }
    }
    return AdminHealthModel(
      status: (json['status'] ?? 'UNKNOWN').toString(),
      database: (json['database'] ?? compMap['mongo'] ?? compMap['mongodb'])
          ?.toString(),
      components: compMap,
      raw: json,
    );
  }
}

class ActuatorMeasurement {
  const ActuatorMeasurement({
    required this.statistic,
    required this.value,
  });

  final String statistic;
  final double value;

  factory ActuatorMeasurement.fromJson(Map<String, dynamic> json) {
    return ActuatorMeasurement(
      statistic: (json['statistic'] ?? 'VALUE').toString(),
      value: (json['value'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ActuatorMetricDetailModel {
  const ActuatorMetricDetailModel({
    required this.name,
    this.description,
    this.baseUnit,
    this.measurements = const [],
  });

  final String name;
  final String? description;
  final String? baseUnit;
  final List<ActuatorMeasurement> measurements;

  factory ActuatorMetricDetailModel.fromJson(Map<String, dynamic> json) {
    final rawList = json['measurements'];
    return ActuatorMetricDetailModel(
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      baseUnit: json['baseUnit']?.toString(),
      measurements: rawList is List
          ? rawList
              .whereType<Map>()
              .map(
                (e) => ActuatorMeasurement.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
    );
  }
}

class AdminOfferUsageModel {
  const AdminOfferUsageModel({
    required this.id,
    this.offerId,
    this.bookingId,
    this.customerId,
    this.customerName,
    this.customerEmail,
    this.couponCode,
    this.discountAmount = 0.0,
    this.usedAt,
  });

  final String id;
  final String? offerId;
  final String? bookingId;
  final String? customerId;
  final String? customerName;
  final String? customerEmail;
  final String? couponCode;
  final double discountAmount;
  final DateTime? usedAt;

  factory AdminOfferUsageModel.fromJson(Map<String, dynamic> json) {
    return AdminOfferUsageModel(
      id: (json['id'] ?? '').toString(),
      offerId: json['offerId']?.toString(),
      bookingId: json['bookingId']?.toString(),
      customerId: json['customerId']?.toString(),
      customerName: json['customerName']?.toString(),
      customerEmail: json['customerEmail']?.toString(),
      couponCode: json['couponCode']?.toString(),
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ??
          (json['discount'] as num?)?.toDouble() ??
          0.0,
      usedAt: DateTimeUtils.tryParseDateTime(
        json['usedAt'] ?? json['redeemedAt'] ?? json['createdAt'],
      ),
    );
  }
}

class AdminWalletAdjustResultModel {
  const AdminWalletAdjustResultModel({
    this.balance,
    this.amount = 0.0,
    this.credit = true,
    this.reason,
    this.message,
  });

  final double? balance;
  final double amount;
  final bool credit;
  final String? reason;
  final String? message;

  factory AdminWalletAdjustResultModel.fromJson(Map<String, dynamic> json) {
    return AdminWalletAdjustResultModel(
      balance: (json['balance'] as num?)?.toDouble() ??
          (json['availableBalance'] as num?)?.toDouble(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      credit: json['credit'] ?? true,
      reason: json['reason']?.toString(),
      message: json['message']?.toString(),
    );
  }
}

class AdminCoinsAdjustResultModel {
  const AdminCoinsAdjustResultModel({
    this.coinBalance,
    this.coins = 0,
    this.credit = true,
    this.promotional = true,
    this.reason,
    this.message,
  });

  final int? coinBalance;
  final int coins;
  final bool credit;
  final bool promotional;
  final String? reason;
  final String? message;

  factory AdminCoinsAdjustResultModel.fromJson(Map<String, dynamic> json) {
    return AdminCoinsAdjustResultModel(
      coinBalance: (json['coinBalance'] as num?)?.toInt() ??
          (json['availableCoins'] as num?)?.toInt(),
      coins: (json['coins'] as num?)?.toInt() ?? 0,
      credit: json['credit'] ?? true,
      promotional: json['promotional'] ?? true,
      reason: json['reason']?.toString(),
      message: json['message']?.toString(),
    );
  }
}

class AdminCoinsExpireResultModel {
  const AdminCoinsExpireResultModel({
    this.expiredAccounts = 0,
    this.expiredCoins = 0,
    this.message,
  });

  final int expiredAccounts;
  final int expiredCoins;
  final String? message;

  factory AdminCoinsExpireResultModel.fromJson(Map<String, dynamic> json) {
    return AdminCoinsExpireResultModel(
      expiredAccounts: (json['expiredAccounts'] as num?)?.toInt() ??
          (json['expiredUsers'] as num?)?.toInt() ??
          (json['processedCount'] as num?)?.toInt() ??
          0,
      expiredCoins: (json['expiredCoins'] as num?)?.toInt() ??
          (json['totalExpiredCoins'] as num?)?.toInt() ??
          0,
      message: json['message']?.toString(),
    );
  }
}

class AdminDisputeRefundResultModel {
  const AdminDisputeRefundResultModel({
    this.bookingId,
    this.refundedAmount,
    this.status,
    this.reason,
    this.message,
  });

  final String? bookingId;
  final double? refundedAmount;
  final String? status;
  final String? reason;
  final String? message;

  factory AdminDisputeRefundResultModel.fromJson(Map<String, dynamic> json) {
    return AdminDisputeRefundResultModel(
      bookingId: json['bookingId']?.toString(),
      refundedAmount: (json['refundedAmount'] as num?)?.toDouble() ??
          (json['amount'] as num?)?.toDouble(),
      status: json['status']?.toString(),
      reason: json['reason']?.toString(),
      message: json['message']?.toString(),
    );
  }
}
