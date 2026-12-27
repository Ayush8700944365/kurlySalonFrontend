enum UserRole {
  customer('CUSTOMER', 'Customer'),
  salonOwner('SALON_OWNER', 'Salon Owner'),
  barber('BARBER', 'Barber'),
  admin('ADMIN', 'Admin');

  const UserRole(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static UserRole fromApi(String? raw) {
    return UserRole.values.firstWhere(
      (e) => e.apiValue.toUpperCase() == (raw ?? '').trim().toUpperCase(),
      orElse: () => UserRole.customer,
    );
  }
}

enum BookingType {
  preBooking('PRE_BOOKING', 'Pre-Booking'),
  walkIn('WALK_IN', 'Walk-In');

  const BookingType(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static BookingType fromApi(String? raw) {
    return BookingType.values.firstWhere(
      (e) => e.apiValue.toUpperCase() == (raw ?? '').trim().toUpperCase(),
      orElse: () => BookingType.preBooking,
    );
  }
}

enum BookingStatus {
  pending('PENDING', 'Pending Approval'),
  confirmed('CONFIRMED', 'Confirmed'),
  checkedIn('CHECKED_IN', 'Checked In'),
  inProgress('IN_PROGRESS', 'In Chair'),
  completed('COMPLETED', 'Completed'),
  cancelled('CANCELLED', 'Cancelled'),
  rejected('REJECTED', 'Rejected'),
  noShow('NO_SHOW', 'No Show');

  const BookingStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  bool get isActive =>
      this == pending ||
      this == confirmed ||
      this == checkedIn ||
      this == inProgress;

  static BookingStatus fromApi(String? raw) {
    return BookingStatus.values.firstWhere(
      (e) => e.apiValue.toUpperCase() == (raw ?? '').trim().toUpperCase(),
      orElse: () => BookingStatus.pending,
    );
  }
}

enum BarberLiveStatusValue {
  offDuty('OFF_DUTY', 'Off Duty'),
  onDuty('ON_DUTY', 'On Duty'),
  available('AVAILABLE', 'Available'),
  busy('BUSY', 'Busy'),
  onBreak('ON_BREAK', 'On Break'),
  temporarilyUnavailable('TEMPORARILY_UNAVAILABLE', 'Temp Unavailable'),
  checkedOut('CHECKED_OUT', 'Checked Out');

  const BarberLiveStatusValue(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static BarberLiveStatusValue fromApi(String? raw) {
    return BarberLiveStatusValue.values.firstWhere(
      (e) => e.apiValue.toUpperCase() == (raw ?? '').trim().toUpperCase(),
      orElse: () => BarberLiveStatusValue.offDuty,
    );
  }
}

enum PaymentMethod {
  payAtSalon('PAY_AT_SALON', 'Pay at Salon', isDigital: false),
  cash('CASH', 'Cash', isDigital: false),
  upi('UPI', 'UPI', isDigital: true),
  card('CARD', 'Card', isDigital: true),
  online('ONLINE', 'Online', isDigital: true);

  const PaymentMethod(this.apiValue, this.label, {required this.isDigital});
  final String apiValue;
  final String label;
  final bool isDigital;

  static PaymentMethod fromApi(String? raw) {
    return PaymentMethod.values.firstWhere(
      (e) => e.apiValue.toUpperCase() == (raw ?? '').trim().toUpperCase(),
      orElse: () => PaymentMethod.payAtSalon,
    );
  }
}

enum PaymentStatus {
  pending('PENDING', 'Pending'),
  paid('PAID', 'Paid'),
  failed('FAILED', 'Failed'),
  refunded('REFUNDED', 'Refunded');

  const PaymentStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static PaymentStatus fromApi(String? raw) {
    return PaymentStatus.values.firstWhere(
      (e) => e.apiValue.toUpperCase() == (raw ?? '').trim().toUpperCase(),
      orElse: () => PaymentStatus.pending,
    );
  }
}

enum SalonStatus {
  pending('PENDING', 'Pending'),
  approved('APPROVED', 'Approved'),
  rejected('REJECTED', 'Rejected'),
  suspended('SUSPENDED', 'Suspended');

  const SalonStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static SalonStatus fromApi(String? raw) {
    return SalonStatus.values.firstWhere(
      (e) => e.apiValue.toUpperCase() == (raw ?? '').trim().toUpperCase(),
      orElse: () => SalonStatus.pending,
    );
  }
}

enum NotificationType {
  bookingCreated('BOOKING_CREATED', 'Booking Created'),
  bookingApproved('BOOKING_APPROVED', 'Booking Approved'),
  bookingRejected('BOOKING_REJECTED', 'Booking Rejected'),
  bookingCancelled('BOOKING_CANCELLED', 'Booking Cancelled'),
  bookingCheckedIn('BOOKING_CHECKED_IN', 'Checked In'),
  bookingStarted('BOOKING_STARTED', 'Service Started'),
  bookingCompleted('BOOKING_COMPLETED', 'Service Completed'),
  bookingNoShow('BOOKING_NO_SHOW', 'Marked No Show'),
  bookingRescheduled('BOOKING_RESCHEDULED', 'Booking Rescheduled'),
  paymentReceived('PAYMENT_RECEIVED', 'Payment Received'),
  paymentRefunded('PAYMENT_REFUNDED', 'Payment Refunded'),
  salonStatusUpdated('SALON_STATUS_UPDATED', 'Salon Status Updated'),
  reviewReceived('REVIEW_RECEIVED', 'Review Received');

  const NotificationType(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static NotificationType fromApi(String? raw) {
    return NotificationType.values.firstWhere(
      (e) => e.apiValue.toUpperCase() == (raw ?? '').trim().toUpperCase(),
      orElse: () => NotificationType.bookingCreated,
    );
  }
}
