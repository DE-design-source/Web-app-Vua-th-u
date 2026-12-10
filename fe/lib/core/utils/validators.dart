final RegExp _phone = RegExp(r'^0\d{9,10}$');
final RegExp _bankNumber = RegExp(r'^\d{6,20}$');

/// Bỏ dấu cách, chấm, gạch; đổi +84 / 84 thành 0.
String normalizePhone(String value) {
  final digits = value.replaceAll(RegExp(r'[\s.\-]'), '');
  if (digits.startsWith('+84')) return '0${digits.substring(3)}';
  if (digits.startsWith('84') && digits.length >= 11) {
    return '0${digits.substring(2)}';
  }
  return digits;
}

/// Ô nhập có sẵn +84: "912 345 678" thành "+84912345678"; đã gõ 0, +84 hoặc 84 (đủ 11 số) thì giữ nguyên.
String withVietnamCode(String value) {
  final v = value.trim();
  if (v.isEmpty || v.startsWith('0') || v.startsWith('+')) return v;
  final digits = v.replaceAll(RegExp(r'[\s.\-]'), '');
  return digits.startsWith('84') && digits.length == 11 ? v : '+84$v';
}

String? validatePhone(String value) => _phone.hasMatch(normalizePhone(value))
    ? null
    : 'Số điện thoại chưa đúng, ví dụ 0912345678.';

String? validateRequired(String value, String label) =>
    value.trim().isEmpty ? 'Nhập $label.' : null;

String? validateBankNumber(String value) =>
    _bankNumber.hasMatch(value.replaceAll(RegExp(r'[\s.\-]'), ''))
    ? null
    : 'Số tài khoản gồm 6 đến 20 chữ số.';
