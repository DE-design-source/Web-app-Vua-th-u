import 'dart:js_interop';

/// Ô SĐT web đăng nhập gửi sang app qua sessionStorage (cùng tab, cùng tên miền), không đặt trong link
/// để SĐT không nằm trên thanh địa chỉ, lịch sử trình duyệt, nhật ký máy chủ (góp ý 18/12/2026).
const _phoneKey = 'vuathau.appPhone';

@JS('location')
external _Location get _location;

@JS('history')
external _History get _history;

@JS('sessionStorage')
external _Storage get _session;

extension type _Location._(JSObject _) implements JSObject {
  external String get href;
}

extension type _History._(JSObject _) implements JSObject {
  external JSAny? get state;
  external void replaceState(JSAny? data, String unused, String url);
}

extension type _Storage._(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void removeItem(String key);
}

/// Đọc `as` (và SĐT) của link mở app từ web rồi xoá khỏi thanh địa chỉ; đọc 1 lần.
/// Link cũ còn `phone=` trong địa chỉ vẫn dùng được, nhưng cũng bị xoá khỏi thanh địa chỉ ngay.
Map<String, String> readLoginLink() {
  final out = <String, String>{};
  try {
    final url = Uri.parse(_location.href);
    final q = url.queryParameters;
    if (q['as'] != null) out['as'] = q['as']!;
    final saved = _session.getItem(_phoneKey);
    _session.removeItem(_phoneKey);
    final phone = q['phone'] ?? saved;
    if (phone != null && phone.isNotEmpty) out['phone'] = phone;
    if (q.containsKey('as') || q.containsKey('phone')) {
      final rest = Map.of(q)
        ..remove('as')
        ..remove('phone');
      final query = rest.isEmpty ? '' : '?${Uri(queryParameters: rest).query}';
      final hash = url.hasFragment ? '#${url.fragment}' : '';
      _history.replaceState(_history.state, '', '${url.path}$query$hash');
    }
  } on Object {
    // trình duyệt chặn sessionStorage / history: coi như không có link
  }
  return out;
}
