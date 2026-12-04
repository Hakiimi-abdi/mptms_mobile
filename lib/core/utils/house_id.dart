/// 'CA-KU-0042' -> 'CA-KU-0043'. Keeps the prefix and the zero padding.
/// Returns '' when the ID does not end in a number.
String incrementHouseId(String id) {
  final m = RegExp(r'^(.*?)(\d+)$').firstMatch(id.trim());
  if (m == null) return '';
  final digits = m.group(2)!;
  final next = (int.parse(digits) + 1).toString().padLeft(digits.length, '0');
  return '${m.group(1)}$next';
}

bool isValidHouseId(String id) => RegExp(r'^[A-Z0-9-]{3,20}$').hasMatch(id);
