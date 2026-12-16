abstract final class Env {
  /// Máy chủ: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080`.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );
  static const String appVersion = '1.0.21';

  /// Ô bản đồ Vietmap qua proxy có lưu đệm của máy chủ mình (`/tiles/vn/...`): khóa nằm ở máy chủ,
  /// Vietmap lỗi thì máy chủ trả ô OSM; đổi bằng `--dart-define=MAP_TILE_URL=...`.
  static const String mapTileUrl = String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: '$apiBaseUrl/tiles/vn/{z}/{x}/{y}.png',
  );
  static const String mapAttribution = '© VIETMAP · © OpenStreetMap';
}
