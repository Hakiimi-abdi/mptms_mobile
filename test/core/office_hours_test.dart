import 'package:flutter_test/flutter_test.dart';
import 'package:mptms_mobile/core/constants/office_hours.dart';

void main() {
  test('slots run 08:00 to 16:30', () {
    final s = appointmentSlots();
    expect(s.length, 18);
    expect(slotLabel(s.first), '08:00');
    expect(slotLabel(s.last), '16:30');
  });

  test('Friday is closed', () {
    expect(isOfficeDay(DateTime(2026, 12, 4)), isFalse); // a Friday
    expect(isOfficeDay(DateTime(2026, 12, 5)), isTrue);
  });

  test('nextOfficeDay skips Friday', () {
    expect(nextOfficeDay(DateTime(2026, 12, 4)), DateTime(2026, 12, 5));
  });
}
