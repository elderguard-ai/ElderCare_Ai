import 'package:flutter_test/flutter_test.dart';
import 'package:elder_guard_app/core/utils/email.dart';

void main() {
  test('optional caregiver email allows an omitted value and tagged mailbox', () {
    expect(isOptionalEmailValid('  '), isTrue);
    expect(isOptionalEmailValid(' test.user+family@example.org '), isTrue);
    for (final bad in ['@', 'a@', 'a@@b.co', 'a b@test.org', 'a@b..org']) {
      expect(isOptionalEmailValid(bad), isFalse, reason: bad);
    }
  });
}
