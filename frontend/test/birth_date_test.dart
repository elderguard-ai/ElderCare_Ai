import 'package:flutter_test/flutter_test.dart';
import 'package:elder_guard_app/core/utils/birth_date.dart';

void main() {
  final today = DateTime(2026, 4, 15);
  test('age changes on the birthday, including input with spaces', () {
    expect(ageFromBirthDate('15 / 04 / 1986', today: today), 40);
    expect(ageFromBirthDate('16/04/1986', today: today), 39);
    expect(ageFromBirthDate('15/4/1906', today: today), 120);
    expect(ageFromBirthDate('29/02/1960', today: today), 66);
  });

  test('rejects rolled dates, future dates and stray text', () {
    for (final value in [
      '31/04/1965',
      '29/02/1959',
      '0/1/1970',
      '1/13/1940',
      '16/04/2026',
      '1/1/1950 extra',
      '1a2b1950',
    ]) {
      expect(ageFromBirthDate(value, today: today), isNull, reason: value);
    }
  });
}
