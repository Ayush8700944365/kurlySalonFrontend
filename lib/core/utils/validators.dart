/// Exact validation rules aligned with KurlySaloon Backend Audit Section 5 #2.
class Validators {
  Validators._();

  static final RegExp _emailRegex =
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _tenDigitPhoneRegex = RegExp(r'^[0-9]{10}$');
  static final RegExp _indianMobileRegex = RegExp(r'^[6-9]\d{9}$');
  static final RegExp _pincodeRegex = RegExp(r'^[1-9][0-9]{5}$');
  static final RegExp _otpRegex = RegExp(r'^\d{6}$');

  static String? requiredText(String? v, String label, {int? min, int? max}) {
    final val = (v ?? '').trim();
    if (val.isEmpty) return '$label is required';
    if (min != null && val.length < min) {
      return '$label must be at least $min characters';
    }
    if (max != null && val.length > max) {
      return '$label cannot exceed $max characters';
    }
    return null;
  }

  static String? email(String? v) {
    final val = (v ?? '').trim();
    if (val.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(val)) return 'Enter a valid email address';
    return null;
  }

  /// Used for Customer/Owner registration & Barber creation (`^[0-9]{10}$`).
  static String? tenDigitPhone(String? v) {
    final val = (v ?? '').trim();
    if (val.isEmpty) return 'Phone number is required';
    if (!_tenDigitPhoneRegex.hasMatch(val)) {
      return 'Enter a valid 10-digit phone number';
    }
    return null;
  }

  /// Used for Salon & Branch forms (`^[6-9]\d{9}$`).
  static String? indianMobile(String? v) {
    final val = (v ?? '').trim();
    if (val.isEmpty) return 'Mobile number is required';
    if (!_indianMobileRegex.hasMatch(val)) {
      return 'Enter a valid 10-digit Indian mobile starting with 6–9';
    }
    return null;
  }

  static String? pincode(String? v, {bool allowEmpty = false}) {
    final val = (v ?? '').trim();
    if (val.isEmpty) return allowEmpty ? null : 'Pincode is required';
    if (!_pincodeRegex.hasMatch(val)) {
      return 'Enter a valid 6-digit pincode (cannot start with 0)';
    }
    return null;
  }

  static String? password(String? v, {int min = 8, int? max}) {
    final val = v ?? '';
    if (val.isEmpty) return 'Password is required';
    if (val.length < min) return 'Password must be at least $min characters';
    if (max != null && val.length > max) {
      return 'Password cannot exceed $max characters';
    }
    return null;
  }

  static String? otp(String? v) {
    final val = (v ?? '').trim();
    if (!_otpRegex.hasMatch(val)) return 'Enter the 6-digit OTP';
    return null;
  }

  static String? positiveNumber(String? v, String label) {
    final val = (v ?? '').trim();
    final parsed = double.tryParse(val);
    if (parsed == null || parsed <= 0) return '$label must be greater than 0';
    return null;
  }

  static String? durationMinutes(String? v) {
    final parsed = int.tryParse((v ?? '').trim());
    if (parsed == null || parsed < 5 || parsed > 480) {
      return 'Duration must be 5–480 minutes';
    }
    return null;
  }

  static String? latitude(String? v, {bool allowEmpty = false}) {
    final val = (v ?? '').trim();
    if (val.isEmpty) return allowEmpty ? null : 'Latitude is required';
    final parsed = double.tryParse(val);
    if (parsed == null || parsed < -90 || parsed > 90) {
      return 'Latitude must be between -90 and 90';
    }
    return null;
  }

  static String? longitude(String? v, {bool allowEmpty = false}) {
    final val = (v ?? '').trim();
    if (val.isEmpty) return allowEmpty ? null : 'Longitude is required';
    final parsed = double.tryParse(val);
    if (parsed == null || parsed < -180 || parsed > 180) {
      return 'Longitude must be between -180 and 180';
    }
    return null;
  }
}
