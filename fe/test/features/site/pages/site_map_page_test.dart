import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/site/pages/site_map_page.dart';
import 'package:buildmap/features/site/site_map_controller.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_map_pin.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_site_repository.dart';

Future<void> _open(
  WidgetTester tester,
  FakeSiteRepository repository, {
  LocationService location = const FakeLocationService(),
  bool guest = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = SiteMapController(repository, location, guest: guest);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: SiteMapPage(
        controller: controller,
        config: AppConfigModel.fromJson(configJson),
        onChanged: () {},
        tileUrl: '',
        guest: guest,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _CountingLocation extends FakeLocationService {
  _CountingLocation();

  int calls = 0;

  @override
  Future<LocationResult> current() {
    calls++;
    return super.current();
  }
}

MapCamera _camera(WidgetTester tester) =>
    MapCamera.of(tester.element(find.byType(MarkerLayer)));

SiteMapModel _mine(List<LatLng> points) => SiteMapModel(
  mine: [
    for (final (i, p) in points.indexed)
      MySiteModel(
        id: i + 1,
        lat: p.latitude,
        lng: p.longitude,
        status: 'draft',
        address: 'Công trình ${i + 1}',
        lastAt: DateTime.utc(2026, 12),
        recent: true,
      ),
  ],
  others: const [],
  dupDays: 30,
);

int? _count(WidgetTester tester, String label) => tester
    .widget<AppFilterChip>(find.widgetWithText(AppFilterChip, label))
    .count;

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.tap(find.byTooltip('Tìm'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lỗi tải hiện câu báo, bấm Thử lại thì tải lại', (tester) async {
    final repository = FakeSiteRepository(sampleSites, failures: 1);
    await _open(tester, repository);

    expect(find.text('Mất mạng'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    expect(repository.calls, 1);

    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(repository.calls, 2);
    expect(find.text('Tất cả'), findsOneWidget);
  });

  testWidgets('hiện tiêu đề và chip lọc kèm số', (tester) async {
    await _open(tester, FakeSiteRepository(sampleSites));

    expect(find.text('Bản đồ công trình'), findsOneWidget);
    expect(find.text('Của bạn và nơi đã có người chụp'), findsOneWidget);
    expect(find.text('Tìm địa chỉ, công ty, nhà thầu…'), findsOneWidget);
    expect(find.text('© VIETMAP · © OpenStreetMap'), findsOneWidget);
    expect(_count(tester, 'Tất cả'), 5);
    expect(_count(tester, 'Của bạn'), 2);
    expect(_count(tester, 'Chưa quá 30 ngày'), 2);
    expect(_count(tester, 'Cần cập nhật'), 1);
    expect(find.byTooltip('Thu nhập'), findsOneWidget);
    expect(find.byTooltip('Tài khoản và cài đặt'), findsNothing);
  });

  testWidgets(
    'khách: bản đồ công khai, nút người (Cài đặt hồ sơ) thay Thu nhập',
    (tester) async {
      final repository = FakeSiteRepository(sampleSites);
      await _open(tester, repository, guest: true);

      expect((repository.publicCalls, repository.calls), (1, 0));
      expect(find.text('Công trình đã có người chụp'), findsOneWidget);
      expect(find.byTooltip('Tài khoản và cài đặt'), findsOneWidget);
      expect(find.byTooltip('Thu nhập'), findsNothing);
      expect(find.byTooltip('Tài khoản'), findsNothing);
      expect(find.text('Tìm địa chỉ, công ty, nhà thầu…'), findsNothing);
      expect(find.widgetWithText(AppFilterChip, 'Của bạn'), findsNothing);
      expect(_count(tester, 'Tất cả'), 2);
      expect(_count(tester, 'Chưa quá 30 ngày'), 1);
      expect(_count(tester, 'Cần cập nhật'), 1);
    },
  );

  testWidgets('khách: bấm ghim công trình mở chi tiết công khai', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = FakeSiteRepository(
      sampleSites,
      public: const SiteMapModel(
        mine: [],
        others: [OtherSiteModel(id: 41, lat: 10, lng: 106, recent: true)],
        dupDays: 30,
      ),
    );
    final controller = SiteMapController(
      repository,
      const FakeLocationService(),
      guest: true,
    );
    addTearDown(controller.dispose);
    final pushed = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SiteMapPage(
          controller: controller,
          config: AppConfigModel.fromJson(configJson),
          onChanged: () {},
          tileUrl: '',
          guest: true,
        ),
        onGenerateRoute: (settings) {
          pushed.add(settings.name ?? '');
          return MaterialPageRoute<void>(builder: (_) => const SizedBox());
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppMapPin));
    await tester.pumpAndSettle();
    expect(pushed, [AppRoutes.publicSite(41)]);
  });

  testWidgets('tìm không thấy thì báo', (tester) async {
    final repository = FakeSiteRepository(sampleSites);
    await _open(tester, repository);

    await _search(tester, 'abc');
    expect(repository.searches, ['abc']);
    expect(
      find.text(
        'Không thấy địa điểm này. Ghi rõ hơn: số nhà, tên đường, phường, tỉnh.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('tìm thấy một nơi: khoanh vùng, đếm công trình trong bán kính', (
    tester,
  ) async {
    await _open(tester, FakeSiteRepository(sampleSites));

    await _search(tester, 'Đà Nẵng');
    expect(find.text('Trong bán kính 1 km: 2 công trình'), findsOneWidget);
    expect(find.byType(CircleLayer), findsOneWidget);
    await tester.tap(find.widgetWithText(AppFilterChip, '5 km'));
    await tester.pumpAndSettle();
    expect(find.text('Trong bán kính 5 km: 2 công trình'), findsOneWidget);
    await tester.tap(find.byTooltip('Xoá tìm kiếm'));
    await tester.pumpAndSettle();
    expect(find.byType(CircleLayer), findsNothing);
  });

  testWidgets('nhiều kết quả: chọn một, rồi Chọn kết quả khác', (tester) async {
    await _open(tester, FakeSiteRepository(sampleSites));

    await _search(tester, 'Lê Lợi');
    expect(find.text('Hùng Phát'), findsOneWidget);
    expect(find.text('12 Lê Lợi, Đà Nẵng'), findsOneWidget);
    await tester.tap(find.text('Lê Lợi, Huế'));
    await tester.pumpAndSettle();
    expect(find.text('Trong bán kính 1 km: 0 công trình'), findsOneWidget);
    await tester.tap(find.text('Chọn kết quả khác (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Hùng Phát'), findsOneWidget);
  });

  testWidgets('không lấy được vị trí thì báo lý do', (tester) async {
    await _open(
      tester,
      FakeSiteRepository(sampleSites),
      location: const FakeLocationService(
        LocationResult.failed(LocationProblem.denied),
      ),
    );

    await tester.tap(find.byTooltip('Về vị trí của tôi'));
    await tester.pumpAndSettle();
    expect(
      find.text(const LocationResult.failed(LocationProblem.denied).message),
      findsOneWidget,
    );
  });

  testWidgets(
    'nhiều công trình: khung nhìn vừa đủ tất cả, không tự xin vị trí',
    (tester) async {
      const a = LatLng(16.05, 108.2);
      const b = LatLng(16.47, 107.6);
      final location = _CountingLocation();
      await _open(
        tester,
        FakeSiteRepository(_mine([a, b])),
        location: location,
      );

      final camera = _camera(tester);
      expect(camera.visibleBounds.contains(a), isTrue);
      expect(camera.visibleBounds.contains(b), isTrue);
      expect(camera.zoom, greaterThan(5.5));
      expect(camera.zoom, lessThanOrEqualTo(15));
      expect(location.calls, 0);
    },
  );

  testWidgets('một công trình: cận cảnh ngay công trình đó', (tester) async {
    const a = LatLng(10.77, 106.7);
    await _open(tester, FakeSiteRepository(_mine([a])));

    final camera = _camera(tester);
    expect(camera.center.latitude, closeTo(a.latitude, 1e-6));
    expect(camera.center.longitude, closeTo(a.longitude, 1e-6));
    expect(camera.zoom, 15);
  });

  testWidgets('chưa có công trình: xem cả nước', (tester) async {
    await _open(tester, FakeSiteRepository(_mine([])));

    final camera = _camera(tester);
    expect(camera.center, const LatLng(16, 107.5));
    expect(camera.zoom, 5.5);
  });

  testWidgets('cả nước: ghim gần nhau gom thành cụm có số, bấm thì phóng vào', (
    tester,
  ) async {
    final others = [
      for (var i = 0; i < 40; i++)
        OtherSiteModel(lat: 10.95 + i * 0.001, lng: 106.82, recent: true),
    ];
    await _open(
      tester,
      FakeSiteRepository(
        SiteMapModel(mine: const [], others: others, dupDays: 30),
      ),
    );

    expect(find.byType(AppMapPin), findsNothing);
    expect(find.byType(AppMapCluster), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppMapCluster),
        matching: find.text('40'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('40 công trình, bấm để phóng to'),
      findsOneWidget,
    );
    final before = _camera(tester).zoom;

    await tester.tap(find.byType(AppMapCluster));
    await tester.pumpAndSettle();
    expect(_camera(tester).zoom, greaterThan(before));
    // cụm lớn tách ra: nhiều cụm nhỏ hoặc ghim lẻ
    expect(
      find.byType(AppMapCluster).evaluate().length +
          find.byType(AppMapPin).evaluate().length,
      greaterThan(1),
    );
  });
}
