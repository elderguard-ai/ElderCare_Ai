/// Reject impossible calendar dates before deriving completed years.
int? ageFromBirthDate(String input, {DateTime? today}) {
  final match = RegExp(r'^(\d{1,2})\s*/\s*(\d{1,2})\s*/\s*(\d{4})$').firstMatch(input.trim());
  if (match == null) return null;
  final day = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final year = int.parse(match[3]!);
  final date = DateTime.utc(year, month, day);
  if (year == 0 || date.month != month || date.day != day) return null;
  final now = today ?? DateTime.now();
  final beforeBirthday = now.month < month || (now.month == month && now.day < day);
  final age = now.year - year - (beforeBirthday ? 1 : 0);
  return age < 0 ? null : age;
}
