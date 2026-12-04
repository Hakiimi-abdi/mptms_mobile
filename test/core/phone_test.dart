import 'package:flutter_test/flutter_test.dart';
import 'package:mptms_mobile/core/utils/phone.dart';

void main() {
  test('accepts common Somali formats', () {
    for (final input in [
      '0615551234',
      '615551234',
      '252615551234',
      '+252615551234',
      '+252 61 555 1234',
      '00252615551234',
      '061-555-1234',
      '  0615551234  ',
    ]) {
      expect(normalizePhone(input), '+252615551234', reason: input);
    }
  });

  test('rejects invalid input', () {
    for (final input in ['', 'abc', '12345', '06155512345', '+2526155512']) {
      expect(normalizePhone(input), isNull, reason: input);
    }
  });

  test('is idempotent', () {
    expect(normalizePhone('+252615551234'), '+252615551234');
  });

  test('formatPhone groups Somali numbers', () {
    expect(formatPhone('+252615551234'), '+252 61 555 1234');
  });
}
