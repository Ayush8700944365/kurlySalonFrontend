import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';

class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.bookingId,
    this.bookingReference,
    this.transactionReference,
    this.amount = 0.0,
    this.currency = 'INR',
    required this.paymentMethod,
    required this.status,
    this.providerReference,
    this.paidAt,
    this.createdAt,
  });

  final String id;
  final String bookingId;
  final String? bookingReference;
  final String? transactionReference;
  final double amount;
  final String currency;
  final PaymentMethod paymentMethod;
  final PaymentStatus status;
  final String? providerReference;
  final DateTime? paidAt;
  final DateTime? createdAt;

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: (json['id'] ?? json['paymentId'] ?? '').toString(),
      bookingId: (json['bookingId'] ?? '').toString(),
      bookingReference: json['bookingReference']?.toString(),
      transactionReference: json['transactionReference']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] ?? 'INR').toString(),
      paymentMethod: PaymentMethod.fromApi(json['paymentMethod']?.toString()),
      status: PaymentStatus.fromApi(
        (json['status'] ?? json['paymentStatus'])?.toString(),
      ),
      providerReference: json['providerReference']?.toString(),
      paidAt: DateTimeUtils.tryParseDateTime(json['paidAt']),
      createdAt: DateTimeUtils.tryParseDateTime(json['createdAt']),
    );
  }
}

class ReviewModel {
  const ReviewModel({
    required this.id,
    required this.bookingId,
    this.salonId,
    this.branchId,
    this.customerId,
    this.customerName,
    required this.rating,
    this.comment,
    this.createdAt,
  });

  final String id;
  final String bookingId;
  final String? salonId;
  final String? branchId;
  final String? customerId;
  final String? customerName;
  final int rating;
  final String? comment;
  final DateTime? createdAt;

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: (json['id'] ?? json['reviewId'] ?? '').toString(),
      bookingId: (json['bookingId'] ?? '').toString(),
      salonId: json['salonId']?.toString(),
      branchId: json['branchId']?.toString(),
      customerId: json['customerId']?.toString(),
      customerName: (json['customerName'] ?? 'Customer').toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: json['comment']?.toString(),
      createdAt: DateTimeUtils.tryParseDateTime(json['createdAt']),
    );
  }
}
