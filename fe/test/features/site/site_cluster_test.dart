import 'package:buildmap/features/site/site_cluster.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  const hcm = [LatLng(10.776, 106.700), LatLng(10.777, 106.701)];
  const hanoi = LatLng(21.028, 105.854);
  LatLng at(LatLng p) => p;

  test(
    'thu nhỏ: ghim gần nhau gom 1 cụm, tâm ở giữa; nơi xa thành cụm riêng',
    () {
      final clusters = clusterSites([...hcm, hanoi], at, 6);
      expect(clusters, hasLength(2));
      final big = clusters.firstWhere((c) => !c.isSingle);
      expect(big.items, hasLength(2));
      expect(big.center.latitude, closeTo(10.7765, 1e-9));
      expect(big.center.longitude, closeTo(106.7005, 1e-9));
      expect(clusters.firstWhere((c) => c.isSingle).items.single, hanoi);
    },
  );

  test('phóng gần tới maxZoom: không gom, mỗi ghim một mục', () {
    final clusters = clusterSites(hcm, at, 16);
    expect(clusters.every((c) => c.isSingle), isTrue);
    expect(clusters, hasLength(2));
  });

  test('cụm chỉ đổi theo mức phóng nguyên, không theo phần lẻ', () {
    final a = clusterSites(hcm, at, 8.1);
    final b = clusterSites(hcm, at, 8.9);
    expect(a.length, b.length);
  });

  test('danh sách rỗng: không có cụm', () {
    expect(clusterSites(<LatLng>[], at, 5), isEmpty);
  });

  test('không có hai cụm nào nằm sát nhau (vòng số không che nhau)', () {
    final points = [
      for (var i = 0; i < 60; i++)
        LatLng(10.5 + (i % 10) * 0.08, 106.4 + (i ~/ 10) * 0.08),
    ];
    final clusters = clusterSites(points, at, 9);
    const d = Distance();
    for (final a in clusters) {
      for (final b in clusters) {
        if (identical(a, b)) continue;
        // ở mức phóng 9 gần xích đạo, 56 điểm ảnh khoảng 17 km
        expect(d.as(LengthUnit.Kilometer, a.center, b.center), greaterThan(10));
      }
    }
    expect(clusters.fold<int>(0, (n, c) => n + c.items.length), 60);
  });
}
