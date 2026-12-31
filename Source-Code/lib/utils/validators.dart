class PasswordStrength {
  const PasswordStrength({
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.hasSpecialChar,
  });

  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasDigit;
  final bool hasSpecialChar;

  int get metCount => [
        hasMinLength,
        hasUppercase,
        hasLowercase,
        hasDigit,
        hasSpecialChar,
      ].where((rule) => rule).length;

  double get score => metCount / 5;

  bool get isValid =>
      hasMinLength &&
      hasUppercase &&
      hasLowercase &&
      hasDigit &&
      hasSpecialChar;

  String get label {
    if (metCount <= 1) return 'Very weak';
    if (metCount == 2) return 'Weak';
    if (metCount == 3) return 'Fair';
    if (metCount == 4) return 'Good';
    return 'Strong';
  }
}

abstract final class Validators {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _upperRegex = RegExp(r'[A-Z]');
  static final RegExp _lowerRegex = RegExp(r'[a-z]');
  static final RegExp _digitRegex = RegExp(r'[0-9]');
  static final RegExp _specialRegex = RegExp(r'[!@#\$%\^&\*\(\)_\+\-=\[\]{};:"\\|,.<>\/?`~]');
  static final RegExp _codeRegex = RegExp(r'^\d{6}$');

  static String normalizeEmail(String email) => email.trim().toLowerCase();

  static String? fullName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Enter your full name.';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters.';
    }
    if (trimmed.length > 60) {
      return 'Name must be 60 characters or fewer.';
    }
    return null;
  }

  static String? familyName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.length < 2) {
      return 'Family name must be at least 2 characters.';
    }
    if (trimmed.length > 50) {
      return 'Family name must be 50 characters or fewer.';
    }
    return null;
  }

  static String? email(String? value) {
    final normalized = normalizeEmail(value ?? '');
    if (normalized.isEmpty) {
      return 'Enter your email address.';
    }
    if (!_emailRegex.hasMatch(normalized)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static PasswordStrength checkPasswordStrength(String value) {
    return PasswordStrength(
      hasMinLength: value.length >= 8,
      hasUppercase: _upperRegex.hasMatch(value),
      hasLowercase: _lowerRegex.hasMatch(value),
      hasDigit: _digitRegex.hasMatch(value),
      hasSpecialChar: _specialRegex.hasMatch(value),
    );
  }

  static String? strongPassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Enter a password.';
    }
    final strength = checkPasswordStrength(password);
    if (!strength.hasMinLength) {
      return 'Use at least 8 characters.';
    }
    if (!strength.hasUppercase) {
      return 'Include at least one uppercase letter.';
    }
    if (!strength.hasLowercase) {
      return 'Include at least one lowercase letter.';
    }
    if (!strength.hasDigit) {
      return 'Include at least one number.';
    }
    if (!strength.hasSpecialChar) {
      return 'Include at least one special character.';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if ((value ?? '').isEmpty) {
      return 'Enter your password.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if ((value ?? '').isEmpty) {
      return 'Confirm your password.';
    }
    if (value != original) {
      return 'Passwords do not match.';
    }
    return null;
  }

  static String? verificationCode(String? value, {bool requireNumericSix = true}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Enter the verification code.';
    }
    if (requireNumericSix && !_codeRegex.hasMatch(trimmed)) {
      return 'Enter the 6-digit code.';
    }
    return null;
  }

  static final RegExp _phoneRegex = RegExp(r'^\+?[0-9\s\-()]{7,18}$');

  static String? optionalPhone(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (!_phoneRegex.hasMatch(trimmed)) {
      return 'Enter a valid phone number.';
    }
    return null;
  }

  static String? nonNegativeAmount(String? value, {String label = 'Amount'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Enter $label.';
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed < 0 || parsed > 1000000) {
      return 'Enter a valid $label.';
    }
    return null;
  }

  static String? intRange(
    String? value, {
    required int min,
    required int max,
    required String label,
  }) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Enter $label.';
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < min || parsed > max) {
      return '$label must be between $min and $max.';
    }
    return null;
  }

  static String? doubleRange(
    String? value, {
    required double min,
    required double max,
    required String label,
  }) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Enter $label.';
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed < min || parsed > max) {
      return '$label must be between $min and $max.';
    }
    return null;
  }
}
