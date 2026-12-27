import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/domain/enums/domain_enums.dart';

enum AppFlavor {
  customer('customer', 'KurlySaloon'),
  partner('partner', 'KurlySaloon Partner'),
  admin('admin', 'KurlySaloon Admin'),
  unified('unified', 'KurlySaloon');

  const AppFlavor(this.id, this.appTitle);

  final String id;
  final String appTitle;

  bool get isCustomerApp => this == AppFlavor.customer;
  bool get isPartnerApp => this == AppFlavor.partner;
  bool get isAdminApp => this == AppFlavor.admin;
  bool get allowsGuestExplore =>
      this != AppFlavor.partner && this != AppFlavor.admin;
  bool get allowsCustomerRegistration =>
      this == AppFlavor.customer || this == AppFlavor.unified;
  bool get allowsOwnerRegistration =>
      this == AppFlavor.partner || this == AppFlavor.unified;
  bool get allowsRegistration =>
      allowsCustomerRegistration || allowsOwnerRegistration;

  bool allowsRole(UserRole role) {
    return switch (this) {
      AppFlavor.customer => role == UserRole.customer,
      AppFlavor.partner =>
        role == UserRole.salonOwner || role == UserRole.barber,
      AppFlavor.admin => role == UserRole.admin,
      AppFlavor.unified => true,
    };
  }

  String wrongAppMessage(UserRole actualRole) {
    if (this == AppFlavor.admin) {
      return 'This is a ${actualRole.label} account. Sign in with a Platform Admin account.';
    }
    if (actualRole == UserRole.admin) {
      return 'Platform Admin accounts must sign in through the KurlySaloon Web Admin portal.';
    }
    if (this == AppFlavor.customer) {
      return 'This is a ${actualRole.label} account. Please sign in using the KurlySaloon Partner app.';
    }
    return 'This is a Customer account. Please use the KurlySaloon Customer app to browse and book.';
  }

  static AppFlavor? tryParse(String? raw) {
    final val = (raw ?? '').trim().toLowerCase();
    for (final f in AppFlavor.values) {
      if (f.id == val) return f;
    }
    return null;
  }
}

final appFlavorProvider = Provider<AppFlavor>((ref) => AppFlavor.customer);
