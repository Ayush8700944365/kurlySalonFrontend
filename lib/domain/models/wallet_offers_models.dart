import 'package:kurly_saloon/core/utils/date_time_utils.dart';

class WalletSummaryModel {
  const WalletSummaryModel({
    required this.balance,
    this.currency = 'INR',
    this.coinBalance = 0,
    this.earnedCoins = 0,
    this.redeemedCoins = 0,
    this.coinRedemptionRate,
    this.maxRedeemablePercent,
    this.coinEarningRule,
    this.coinExpirationNote,
  });

  final double balance;
  final String currency;
  final int coinBalance;
  final int earnedCoins;
  final int redeemedCoins;
  final double? coinRedemptionRate;
  final double? maxRedeemablePercent;
  final String? coinEarningRule;
  final String? coinExpirationNote;

  factory WalletSummaryModel.fromJson(Map<String, dynamic> json) {
    return WalletSummaryModel(
      balance: (json['balance'] as num?)?.toDouble() ??
          (json['availableBalance'] as num?)?.toDouble() ??
          0.0,
      currency: (json['currency'] ?? 'INR').toString(),
      coinBalance: (json['coinBalance'] as num?)?.toInt() ?? 0,
      earnedCoins: (json['earnedCoins'] as num?)?.toInt() ?? 0,
      redeemedCoins: (json['redeemedCoins'] as num?)?.toInt() ?? 0,
      coinRedemptionRate: (json['coinRedemptionRate'] as num?)?.toDouble(),
      maxRedeemablePercent: (json['maxRedeemablePercent'] as num?)?.toDouble(),
      coinEarningRule: json['coinEarningRule']?.toString(),
      coinExpirationNote: json['coinExpirationNote']?.toString(),
    );
  }
}

class CoinBalanceModel {
  const CoinBalanceModel({
    required this.coinBalance,
    this.earnedCoins = 0,
    this.redeemedCoins = 0,
    this.coinRedemptionRate,
    this.maxRedeemablePercent,
    this.coinEarningRule,
    this.coinExpirationNote,
  });

  final int coinBalance;
  final int earnedCoins;
  final int redeemedCoins;
  final double? coinRedemptionRate;
  final double? maxRedeemablePercent;
  final String? coinEarningRule;
  final String? coinExpirationNote;

  factory CoinBalanceModel.fromJson(Map<String, dynamic> json) {
    return CoinBalanceModel(
      coinBalance: (json['coinBalance'] as num?)?.toInt() ??
          (json['balance'] as num?)?.toInt() ??
          (json['availableCoins'] as num?)?.toInt() ??
          0,
      earnedCoins: (json['earnedCoins'] as num?)?.toInt() ??
          (json['totalEarned'] as num?)?.toInt() ??
          0,
      redeemedCoins: (json['redeemedCoins'] as num?)?.toInt() ??
          (json['totalRedeemed'] as num?)?.toInt() ??
          0,
      coinRedemptionRate: (json['coinRedemptionRate'] as num?)?.toDouble() ??
          (json['redemptionValuePerCoin'] as num?)?.toDouble(),
      maxRedeemablePercent: (json['maxRedeemablePercent'] as num?)?.toDouble() ??
          (json['maxRedemptionPercent'] as num?)?.toDouble(),
      coinEarningRule:
          (json['coinEarningRule'] ?? json['earningRule'])?.toString(),
      coinExpirationNote:
          (json['coinExpirationNote'] ?? json['expirationRule'])?.toString(),
    );
  }
}

class WalletTopupInitModel {
  const WalletTopupInitModel({
    this.gatewayOrderId,
    required this.amount,
    this.status,
    this.message,
  });

  final String? gatewayOrderId;
  final double amount;
  final String? status;
  final String? message;

  factory WalletTopupInitModel.fromJson(Map<String, dynamic> json) {
    return WalletTopupInitModel(
      gatewayOrderId:
          (json['gatewayOrderId'] ?? json['orderId'])?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString(),
      message: json['message']?.toString(),
    );
  }
}

class WalletTransactionModel {
  const WalletTransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    this.coins = 0,
    required this.description,
    this.reference,
    this.createdAt,
  });

  final String id;
  final String type;
  final double amount;
  final int coins;
  final String description;
  final String? reference;
  final DateTime? createdAt;

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) {
    return WalletTransactionModel(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? json['transactionType'] ?? 'CREDIT').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      coins: (json['coins'] as num?)?.toInt() ??
          (json['coinAmount'] as num?)?.toInt() ??
          0,
      description:
          (json['description'] ?? json['reason'] ?? 'Transaction').toString(),
      reference: (json['reference'] ?? json['idempotencyKey'])?.toString(),
      createdAt: DateTimeUtils.tryParseDateTime(json['createdAt']),
    );
  }
}

class OfferModel {
  const OfferModel({
    required this.id,
    required this.title,
    this.description,
    this.couponCode,
    this.discountType,
    this.discountValue,
    this.discountPercentage,
    this.fixedDiscount,
    this.maxDiscount,
    this.minBookingAmount,
    this.startDate,
    this.endDate,
    this.usageLimit,
    this.perCustomerUsageLimit,
    this.usedCount = 0,
    this.category = 'GLOBAL_OFFERS',
    this.salonId,
    this.applicableServiceIds = const [],
    this.applicableBranchIds = const [],
    this.eligibleCustomerType,
    this.stackable = false,
    this.isActive = true,
  });

  final String id;
  final String title;
  final String? description;
  final String? couponCode;
  final String? discountType;
  final double? discountValue;
  final double? discountPercentage;
  final double? fixedDiscount;
  final double? maxDiscount;
  final double? minBookingAmount;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? usageLimit;
  final int? perCustomerUsageLimit;
  final int usedCount;
  final String category;
  final String? salonId;
  final List<String> applicableServiceIds;
  final List<String> applicableBranchIds;
  final String? eligibleCustomerType;
  final bool stackable;
  final bool isActive;

  bool get isExpired =>
      endDate != null && endDate!.isBefore(DateTime.now());

  double? get effectivePercentage =>
      discountPercentage ??
      ((discountType?.toUpperCase() == 'PERCENTAGE') ? discountValue : null);

  double? get effectiveFixed =>
      fixedDiscount ??
      ((discountType?.toUpperCase() == 'FIXED_AMOUNT') ? discountValue : null);

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    final type = json['discountType']?.toString();
    final val = (json['discountValue'] as num?)?.toDouble();
    final pct = (json['discountPercentage'] as num?)?.toDouble() ??
        (type?.toUpperCase() == 'PERCENTAGE' ? val : null);
    final fixed = (json['fixedDiscount'] as num?)?.toDouble() ??
        (type?.toUpperCase() == 'FIXED_AMOUNT' ? val : null);

    return OfferModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      couponCode: json['couponCode']?.toString(),
      discountType: type,
      discountValue: val,
      discountPercentage: pct,
      fixedDiscount: fixed,
      maxDiscount: (json['maxDiscount'] as num?)?.toDouble(),
      minBookingAmount: (json['minBookingAmount'] as num?)?.toDouble(),
      startDate: DateTimeUtils.tryParseDateTime(json['startDate']),
      endDate: DateTimeUtils.tryParseDateTime(json['endDate']),
      usageLimit: (json['usageLimit'] as num?)?.toInt(),
      perCustomerUsageLimit:
          (json['perCustomerUsageLimit'] as num?)?.toInt(),
      usedCount: (json['usedCount'] as num?)?.toInt() ?? 0,
      category:
          (json['scope'] ?? json['category'] ?? 'GLOBAL_OFFERS').toString(),
      salonId: json['salonId']?.toString(),
      applicableServiceIds: (json['applicableServiceIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      applicableBranchIds: (json['applicableBranchIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      eligibleCustomerType: json['eligibleCustomerType']?.toString(),
      stackable: json['stackable'] == true,
      isActive: json['active'] ?? json['isActive'] ?? true,
    );
  }
}

class OfferPerformanceModel {
  const OfferPerformanceModel({
    this.totalRedemptions = 0,
    this.totalDiscountGiven = 0.0,
    this.totalRevenueGenerated = 0.0,
  });

  final int totalRedemptions;
  final double totalDiscountGiven;
  final double totalRevenueGenerated;

  factory OfferPerformanceModel.fromJson(Map<String, dynamic> json) {
    return OfferPerformanceModel(
      totalRedemptions: (json['totalRedemptions'] as num?)?.toInt() ??
          (json['usedCount'] as num?)?.toInt() ??
          0,
      totalDiscountGiven:
          (json['totalDiscountGiven'] as num?)?.toDouble() ?? 0.0,
      totalRevenueGenerated:
          (json['totalRevenueGenerated'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class CheckoutQuoteModel {
  const CheckoutQuoteModel({
    required this.serviceAmount,
    this.discountAmount = 0.0,
    this.appliedOfferCode,
    this.coinsRedeemed = 0,
    this.coinsDiscountAmount = 0.0,
    this.walletAmountUsed = 0.0,
    required this.remainingPayable,
    this.valid = true,
    this.message,
  });

  final double serviceAmount;
  final double discountAmount;
  final String? appliedOfferCode;
  final int coinsRedeemed;
  final double coinsDiscountAmount;
  final double walletAmountUsed;
  final double remainingPayable;
  final bool valid;
  final String? message;

  factory CheckoutQuoteModel.fromJson(Map<String, dynamic> json) {
    return CheckoutQuoteModel(
      serviceAmount: (json['serviceAmount'] as num?)?.toDouble() ??
          (json['baseAmount'] as num?)?.toDouble() ??
          (json['bookingAmount'] as num?)?.toDouble() ??
          0.0,
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ??
          (json['offerDiscount'] as num?)?.toDouble() ??
          0.0,
      appliedOfferCode: (json['appliedOfferCode'] ??
              json['appliedCouponCode'] ??
              json['couponCode'])
          ?.toString(),
      coinsRedeemed: (json['coinsRedeemed'] as num?)?.toInt() ?? 0,
      coinsDiscountAmount:
          (json['coinsDiscountAmount'] as num?)?.toDouble() ??
              (json['coinDiscount'] as num?)?.toDouble() ??
              0.0,
      walletAmountUsed: (json['walletAmountUsed'] as num?)?.toDouble() ??
          (json['walletUsed'] as num?)?.toDouble() ??
          0.0,
      remainingPayable: (json['remainingPayable'] as num?)?.toDouble() ??
          (json['finalPayable'] as num?)?.toDouble() ??
          (json['finalAmount'] as num?)?.toDouble() ??
          0.0,
      valid: json['valid'] ?? true,
      message: json['message']?.toString(),
    );
  }
}
