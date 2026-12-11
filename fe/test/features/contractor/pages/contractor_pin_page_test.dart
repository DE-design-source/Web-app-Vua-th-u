import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/pages/contractor_pin_page.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_contractor_repository.dart';

class _Result {
  LatLng? value;
  bool popped = false;
}

Future<_Result> _open(
  WidgetTester tester,
  FakeContractorRepository repo, {
  LatLng? initial,
  String query = '',
  LocationService location = const FakeLocationService(),
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final result = _Result();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child ?? const SizedBox.shrink(),
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                result.value = await Navigator.push<LatLng>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ContractorPinPage(
                      repo: repo,
                      initial: initial,
                      query: query,
                      location: location,
                      tileUrl: '',
                    ),
                  ),
                );
                result.popped = true;
              },
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Mở'));
  await tester.pumpAndSettle();
  return result;
}

void _near(LatLng? actual, LatLng expected) {
  expect(actual?.latitude, closeTo(expected.latitude, 1e-6));
  expect(actual?.longitude, closeTo(expected.longitude, 1e-6));
}

void main() {
  testWidgets('có vị trí cũ: hiện địa chỉ, Dùng vị trí này trả vị trí đó', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    final result = await _open(
      tester,
      repo,
      initial: const LatLng(16.06, 108.22),
    );
    expect(find.text('Ghim vị trí công trình'), findsOneWidget);
    expect(
      find.text('Kéo bản đồ cho mũi ghim chỉ đúng công trình'),
      findsOneWidget,
    );
    expect(find.text('Vị trí công trình'), findsOneWidget);
    expect(find.text('12 Lê Lợi, Hải Châu, Đà Nẵng'), findsOneWidget);
    expect(repo.calls, ['geocode']);

    await tester.tap(find.text('Dùng vị trí này'));
    await tester.pumpAndSettle();
    expect(result.popped, isTrue);
    _near(result.value, const LatLng(16.06, 108.22));
  });

  testWidgets('chưa có vị trí: tìm theo địa chỉ đang nhập rồi dời bản đồ', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    final result = await _open(tester, repo, query: 'Phường Hải Châu');
    expect(repo.calls.first, 'searchPlace Phường Hải Châu');
    expect(find.text('Phường Hải Châu'), findsOneWidget);
    await tester.tap(find.text('Dùng vị trí này'));
    await tester.pumpAndSettle();
    _near(result.value, const LatLng(16.06, 108.22));
  });

  testWidgets('chưa tìm được thì nhắc kéo bản đồ', (tester) async {
    final repo = FakeContractorRepository()..placeData = null;
    await _open(tester, repo);
    expect(
      find.text('Kéo bản đồ để mũi ghim chỉ đúng công trình.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.tap(find.byTooltip('Tìm'));
    await tester.pumpAndSettle();
    expect(
      find.text('Không tìm thấy địa chỉ này. Kéo bản đồ để ghim tay.'),
      findsOneWidget,
    );
  });

  testWidgets('vị trí của tôi: lấy được thì dời ghim tới đó', (tester) async {
    final repo = FakeContractorRepository();
    final result = await _open(tester, repo);
    await tester.tap(find.byTooltip('Vị trí của tôi'));
    await tester.pumpAndSettle();
    expect(find.text('12 Lê Lợi, Hải Châu, Đà Nẵng'), findsOneWidget);
    await tester.tap(find.text('Dùng vị trí này'));
    await tester.pumpAndSettle();
    _near(result.value, const LatLng(16.05, 108.2));
  });

  testWidgets(
    'chưa chọn chỗ nào: không ghim ở tâm mặc định, kéo bản đồ rồi mới cho',
    (tester) async {
      final repo = FakeContractorRepository()..placeData = null;
      final result = await _open(tester, repo);
      await tester.tap(find.text('Dùng vị trí này'));
      await tester.pumpAndSettle();
      expect(result.popped, isFalse);

      await tester.drag(find.byType(FlutterMap), const Offset(40, 40));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dùng vị trí này'));
      await tester.pumpAndSettle();
      expect(result.popped, isTrue);
      expect(result.value, isNotNull);
    },
  );

  testWidgets('vị trí bị từ chối thì báo ghim tay', (tester) async {
    await _open(
      tester,
      FakeContractorRepository(),
      location: const FakeLocationService(
        LocationResult.failed(LocationProblem.denied),
      ),
    );
    await tester.tap(find.byTooltip('Vị trí của tôi'));
    await tester.pumpAndSettle();
    expect(
      find.text('Chưa cho phép vị trí. Kéo bản đồ để ghim tay.'),
      findsOneWidget,
    );
  });

  testWidgets('quay lại thì không trả vị trí', (tester) async {
    final result = await _open(tester, FakeContractorRepository());
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(result.popped, isTrue);
    expect(result.value, isNull);
  });
}
