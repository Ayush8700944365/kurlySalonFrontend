import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';

class RegisterResponse {
  const RegisterResponse({
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
    required this.message,
  });

  final String userId;
  final String name;
  final String email;
  final UserRole role;
  final String message;

  factory RegisterResponse.fromJson(Map<String, dynamic> json) {
    return RegisterResponse(
      userId: (json['userId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: UserRole.fromApi(json['role']?.toString()),
      message: (json['message'] ?? 'Registration successful').toString(),
    );
  }
}

class ForgotPasswordResponse {
  const ForgotPasswordResponse({
    required this.message,
    this.expiresInMinutes = 10,
    this.devOtp,
  });

  final String message;
  final int expiresInMinutes;
  final String? devOtp;

  factory ForgotPasswordResponse.fromJson(Map<String, dynamic> json) {
    return ForgotPasswordResponse(
      message: (json['message'] ?? 'OTP sent').toString(),
      expiresInMinutes: (json['expiresInMinutes'] as num?)?.toInt() ?? 10,
      devOtp: json['otp']?.toString(),
    );
  }
}

class UserProfileResponse {
  const UserProfileResponse({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.active,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserProfileResponse.fromJson(Map<String, dynamic> json) {
    return UserProfileResponse(
      id: (json['id'] ?? json['userId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      role: UserRole.fromApi(json['role']?.toString()),
      active: json['active'] ?? true,
      createdAt: DateTimeUtils.tryParseDateTime(json['createdAt']),
      updatedAt: DateTimeUtils.tryParseDateTime(json['updatedAt']),
    );
  }
}
