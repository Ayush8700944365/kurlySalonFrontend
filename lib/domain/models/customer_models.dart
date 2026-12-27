import 'package:kurly_saloon/core/utils/date_time_utils.dart';

class CustomerProfileModel {
  const CustomerProfileModel({
    this.id,
    this.userId,
    this.name,
    this.email,
    this.phone,
    this.gender,
    this.dateOfBirth,
    this.profileImageUrl,
    this.addressLine,
    this.city,
    this.state,
    this.pincode,
  });

  final String? id;
  final String? userId;
  final String? name;
  final String? email;
  final String? phone;
  final String? gender;
  final DateTime? dateOfBirth;
  final String? profileImageUrl;
  final String? addressLine;
  final String? city;
  final String? state;
  final String? pincode;

  factory CustomerProfileModel.fromJson(Map<String, dynamic> json) {
    return CustomerProfileModel(
      id: json['id']?.toString(),
      userId: json['userId']?.toString(),
      name: json['name']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      gender: json['gender']?.toString(),
      dateOfBirth: DateTimeUtils.tryParseDateTime(json['dateOfBirth']),
      profileImageUrl: json['profileImageUrl']?.toString(),
      addressLine: json['addressLine']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      pincode: json['pincode']?.toString(),
    );
  }

  Map<String, dynamic> toUpsertJson() {
    return {
      if (gender != null && gender!.trim().isNotEmpty) 'gender': gender!.trim(),
      if (dateOfBirth != null)
        'dateOfBirth': DateTimeUtils.formatLocalDateTime(dateOfBirth!),
      if (profileImageUrl != null && profileImageUrl!.trim().isNotEmpty)
        'profileImageUrl': profileImageUrl!.trim(),
      if (addressLine != null && addressLine!.trim().isNotEmpty)
        'addressLine': addressLine!.trim(),
      if (city != null && city!.trim().isNotEmpty) 'city': city!.trim(),
      if (state != null && state!.trim().isNotEmpty) 'state': state!.trim(),
      if (pincode != null && pincode!.trim().isNotEmpty)
        'pincode': pincode!.trim(),
    };
  }
}
