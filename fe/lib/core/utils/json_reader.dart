import 'package:buildmap/core/network/api_exception.dart';

typedef Json = Map<String, dynamic>;

/// Đọc JSON có kiểm tra kiểu; sai kiểu báo [ApiException.badData].
extension JsonReader on Json {
  T _read<T>(String key) {
    final value = this[key];
    if (value is T) return value;
    throw const ApiException.badData();
  }

  String str(String key) => _read<String>(key);
  int integer(String key) => _read<num>(key).toInt();
  bool flag(String key) => _read<bool>(key);
  Json object(String key) => _read<Json>(key);

  double? doubleOrNull(String key) => _read<num?>(key)?.toDouble();
  double number(String key) => _read<num>(key).toDouble();
  int? intOrNull(String key) => _read<num?>(key)?.toInt();
  Json? objectOrNull(String key) => _read<Json?>(key);

  DateTime time(String key) =>
      timeOrNull(key) ?? (throw const ApiException.badData());

  DateTime? timeOrNull(String key) {
    final value = _read<String?>(key);
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc() ??
        (throw const ApiException.badData());
  }

  List<String> strings(String key) =>
      (this[key] as List? ?? const []).whereType<String>().toList();

  List<T> listOf<T>(String key, T Function(Json) parse) =>
      (this[key] as List? ?? const []).whereType<Json>().map(parse).toList();
}
