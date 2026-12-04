const officeClosedWeekdays = {DateTime.friday};
const officeOpenMinutes = 8 * 60;
const officeCloseMinutes = 17 * 60;
const appointmentSlotMinutes = 30;

bool isOfficeDay(DateTime d) => !officeClosedWeekdays.contains(d.weekday);

List<int> appointmentSlots() => [
  for (
    var m = officeOpenMinutes;
    m + appointmentSlotMinutes <= officeCloseMinutes;
    m += appointmentSlotMinutes
  )
    m,
];

String slotLabel(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

DateTime nextOfficeDay(DateTime from) {
  var d = DateTime(from.year, from.month, from.day);
  while (!isOfficeDay(d)) {
    d = d.add(const Duration(days: 1));
  }
  return d;
}
