import 'package:kurly_saloon/core/utils/date_time_utils.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';

class AdminUserModel {
  const AdminUserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.active = true,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final bool active;
  final DateTime? createdAt;

  factory AdminUserModel.fromJson(Map<String, dynamic> json) {
    return AdminUserModel(
      id: (json['id'] ?? json['userId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      role: UserRole.fromApi(json['role']?.toString()),
      active: json['active'] ?? true,
      createdAt: DateTimeUtils.tryParseDateTime(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson({String? password}) => {
        'name': name,
        'email': email,
        'phone': phone,
        'role': role.apiValue,
        'active': active,
        if (password != null && password.isNotEmpty) 'password': password,
      };
}
