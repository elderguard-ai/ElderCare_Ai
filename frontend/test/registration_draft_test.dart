import 'package:flutter_test/flutter_test.dart';
import 'package:elder_guard_app/core/utils/phone.dart';
import 'package:elder_guard_app/models/registration_draft.dart';

void main() {
  test('formatted phone numbers serialize consistently for both contacts', () {
    final draft = ElderlyRegistrationDraft()
      ..phone = '+94 (77) 123-4567'
      ..emergencyContactPhone = '071 222 3333'
      ..primaryDoctor = '  '
      ..password = '  keep spaces  ';
    final json = draft.toJson();
    expect(json['phone'], '+94771234567');
    expect(json['emergency_contact_phone'], '0712223333');
    expect(json.containsKey('primary_doctor'), isFalse);
    expect(json['password'], draft.password);
  });

  test('only one leading plus and 7 to 15 digits are accepted', () {
    expect(isValidPhone('123-4567'), isTrue);
    expect(isValidPhone('+123456789012345'), isTrue);
    for (final bad in ['123456', '1234567890123456', 'call1234567', '123+4567', '++1234567', '1234567#']) {
      expect(isValidPhone(bad), isFalse, reason: bad);
    }
  });
}
