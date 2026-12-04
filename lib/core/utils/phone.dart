String? normalizePhone(String input, {String countryCode = '252'}) {
  final s = input.trim();
  if (s.isEmpty) return null;
  if (!RegExp(r'^\+?[0-9\s\-().]+$').hasMatch(s)) return null;

  var digits = s.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;

  const nationalLength = 9;
  final fullLength = countryCode.length + nationalLength;

  if (s.startsWith('+')) {
    if (digits.startsWith('0')) return null;
  } else if (digits.startsWith('00')) {
    digits = digits.substring(2);
  } else if (digits.startsWith(countryCode) && digits.length == fullLength) {
  } else if (digits.startsWith('0') && digits.length == nationalLength + 1) {
    digits = countryCode + digits.substring(1);
  } else if (digits.length == nationalLength) {
    digits = countryCode + digits;
  } else {
    return null;
  }

  if (digits.length < 8 || digits.length > 15) return null;
  if (digits.startsWith(countryCode) && digits.length != fullLength) {
    return null;
  }
  return '+$digits';
}

String formatPhone(String normalized) {
  if (normalized.startsWith('+252') && normalized.length == 13) {
    final n = normalized.substring(4);
    return '+252 ${n.substring(0, 2)} ${n.substring(2, 5)} ${n.substring(5)}';
  }
  return normalized;
}
