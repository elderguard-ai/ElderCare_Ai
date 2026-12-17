/// Phone numbers are stored without spaces or dashes, so "+94 77 123 4567" and "+94771234567"
/// are the same account at registration and sign-in.
String normalizePhone(String input) => input.replaceAll(RegExp(r"[\s\-()]"), "");

/// The API receives digits with an optional leading country-code prefix.
bool isValidPhone(String value) => RegExp(r'^\+?[0-9]{7,15}$').hasMatch(normalizePhone(value));
