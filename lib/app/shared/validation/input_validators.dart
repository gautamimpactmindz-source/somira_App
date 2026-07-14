class InputValidators {
  InputValidators._();

  static final RegExp _nameAllowed = RegExp(
    r"^[\p{L}\p{M}]+(?:[ '\-][\p{L}\p{M}]+)*$",
    unicode: true,
  );
  static final RegExp _email = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  static final RegExp _passwordAsciiOnly = RegExp(r'^[\x20-\x7E]+$');

  static const int editProfileNameMaxLength = 16;
  static const int defaultNameMaxLength = 50;
  static const int passwordMinLength = 8;
  static const int passwordMaxLength = 16;

  static String sanitizeName(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  static bool isValidName(String value, {int maxLength = defaultNameMaxLength}) =>
      nameError(value, maxLength: maxLength) == null;

  static String? nameError(String value, {int maxLength = defaultNameMaxLength}) {
    final name = sanitizeName(value);
    if (name.isEmpty) {
      return 'Please enter your name.';
    }
    if (name.length < 2) {
      return 'Name must be at least 2 characters.';
    }
    if (name.length > maxLength) {
      return 'Name must be $maxLength characters or fewer.';
    }
    if (!_nameAllowed.hasMatch(name)) {
      return 'Name can only contain letters, spaces, hyphens, and apostrophes.';
    }
    return null;
  }

  static bool isValidEmail(String value) => emailError(value) == null;

  static String? emailError(String value) {
    final email = value.trim();
    if (email.isEmpty) {
      return 'Please enter your email address.';
    }
    if (!_email.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  static String? passwordError(String value) {
    if (value.isEmpty) {
      return 'Please enter a password.';
    }
    if (!_passwordAsciiOnly.hasMatch(value)) {
      return 'Password can only contain ASCII characters.';
    }
    if (value.length < passwordMinLength) {
      return 'Password must be at least $passwordMinLength characters.';
    }
    if (value.length > passwordMaxLength) {
      return 'Password must be $passwordMaxLength characters or fewer.';
    }
    return null;
  }

  static String? loginPasswordError(String value) {
    if (value.isEmpty) {
      return 'Please enter your password.';
    }
    if (!_passwordAsciiOnly.hasMatch(value)) {
      return 'Password can only contain ASCII characters.';
    }
    if (value.length > passwordMaxLength) {
      return 'Password must be $passwordMaxLength characters or fewer.';
    }
    return null;
  }

  static String? confirmPasswordError(String password, String confirm) {
    if (confirm.isEmpty) {
      return 'Please re-enter your password.';
    }
    if (password != confirm) {
      return 'Passwords do not match.';
    }
    return null;
  }
}
