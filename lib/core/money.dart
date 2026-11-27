int parsePaise(String input) {
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(input.trim());
  if (match == null) throw const FormatException();
  final value =
      BigInt.parse(match[1]!) * BigInt.from(100) +
      BigInt.parse((match[2] ?? '').padRight(2, '0'));
  if (!value.isValidInt) throw const FormatException();
  return value.toInt();
}

String rupees(int value) {
  final digits = BigInt.from(value).abs().toString().padLeft(3, '0');
  var whole = digits.substring(0, digits.length - 2);
  if (whole.length > 3) {
    final prefix = whole.substring(0, whole.length - 3);
    whole =
        '${prefix.replaceAllMapped(RegExp(r'(\d)(?=(\d{2})+$)'), (m) => '${m[1]},')},${whole.substring(whole.length - 3)}';
  }
  return '${value < 0 ? '−' : ''}₹$whole.${digits.substring(digits.length - 2)}';
}
