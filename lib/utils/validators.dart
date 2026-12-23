/// Reusable validation and phone-normalization helpers.
class Validators {
  Validators._();

  /// Normalizes a user-entered mobile number into E.164 format (+91XXXXXXXXXX).
  static String normalizePhone(String raw, {String defaultCountryCode = '+91'}) {
    final trimmed = raw.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('+')) return trimmed;
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) {
      return '$defaultCountryCode$digits';
    }
    if (digits.length == 12 && digits.startsWith('91')) {
      return '+$digits';
    }
    return '+$digits';
  }

  /// Validates an Indian 10-digit mobile number or full E.164 number.
  static String? phone(String? value, {bool required = true, String label = 'Mobile number'}) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) {
      return required ? '$label is required.' : null;
    }
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final isValidIndia10 = digits.length == 10 && RegExp(r'^[6-9]\d{9}$').hasMatch(digits);
    final isValidIndia12 =
        digits.length == 12 && digits.startsWith('91') && RegExp(r'^91[6-9]\d{9}$').hasMatch(digits);
    final isValidInternational = raw.startsWith('+') && digits.length >= 10 && digits.length <= 15;
    if (!isValidIndia10 && !isValidIndia12 && !isValidInternational) {
      return 'Enter a valid 10-digit mobile number.';
    }
    return null;
  }

  static String? requiredText(String? value, String label, {int minLength = 1}) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return '$label is required.';
    if (text.length < minLength) {
      return '$label must be at least $minLength characters.';
    }
    return null;
  }

  static String? otp(String? value) {
    final digits = (value ?? '').trim();
    if (digits.isEmpty) return 'Enter the 6-digit OTP.';
    if (!RegExp(r'^\d{6}$').hasMatch(digits)) {
      return 'OTP must be exactly 6 digits.';
    }
    return null;
  }

  /// Optional Aadhaar validation (12 digits when supplied).
  static String? optionalAadhaar(String? value) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return null;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 12) {
      return 'Aadhaar number must be exactly 12 digits (or leave blank).';
    }
    return null;
  }
}
