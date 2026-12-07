abstract final class Env {
  /// Máy chủ: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080`.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );
  static const String appVersion = '1.0.5';

  /// Ô bản đồ lấy qua proxy có lưu đệm của máy chủ mình (`/tiles/...`), không gọi thẳng OSM;
  /// đổi bằng `--dart-define=MAP_TILE_URL=...`.
  static const String mapTileUrl = String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: '$apiBaseUrl/tiles/{z}/{x}/{y}.png',
  );
}
