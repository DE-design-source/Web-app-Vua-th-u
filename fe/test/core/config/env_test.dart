import 'package:buildmap/core/config/env.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ô bản đồ mặc định đi qua proxy /tiles của máy chủ API', () {
    const override = String.fromEnvironment('MAP_TILE_URL');
    if (override.isNotEmpty) {
      expect(Env.mapTileUrl, override);
      return;
    }
    expect(Env.mapTileUrl, '${Env.apiBaseUrl}/tiles/{z}/{x}/{y}.png');
    expect(Env.mapTileUrl, startsWith(Env.apiBaseUrl));
    expect(Env.mapTileUrl, endsWith('/tiles/{z}/{x}/{y}.png'));
    expect(Env.mapTileUrl, isNot(contains('openstreetmap.org')));
  });
}
