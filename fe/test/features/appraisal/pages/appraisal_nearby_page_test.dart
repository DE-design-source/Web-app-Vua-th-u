import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/appraisal/appraisal_nearby_controller.dart';
import 'package:buildmap/features/appraisal/pages/appraisal_nearby_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_appraisal_repository.dart';

/// Mở màn quét; route `/appraisals/<id>` là trang chấm giả có nút "Lưu xong" trả `true`.
Future<List<Uri>> _open(
  WidgetTester tester,
  FakeAppraisalRepository repo, {
  LocationService location = const FakeLocationService(),
  double textScale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final opened = <Uri>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: true,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child ?? const SizedBox(),
      ),
      home: AppraisalNearbyPage(
        controller: AppraisalNearbyController(repo, location),
        repository: repo,
        tileUrl: '',
        openUrl: (uri) async {
          opened.add(uri);
          return true;
        },
      ),
      onGenerateRoute: (settings) => MaterialPageRoute<Object?>(
        settings: settings,
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Lưu xong ${settings.name}'),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return opened;
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('định vị, quét 1 km, đổi bán kính, lọc', (tester) async {
    final repo = FakeAppraisalRepository()..scored = {3};
    await _open(tester, repo);

    expect(find.text('Quét quanh tôi'), findsOneWidget);
    expect(find.text('Tìm công trình quanh bạn'), findsOneWidget);
    await _tap(tester, 'Định vị vị trí của tôi');

    expect(find.text('Quét công trình gần đây'), findsOneWidget);
    expect(find.text('Vị trí của bạn (±6 m)'), findsOneWidget);
    expect(find.text('500 m'), findsOneWidget);
    await _tap(tester, 'Quét công trình trong 1 km');

    expect(find.text('1 công trình trong 1 km'), findsOneWidget);
    expect(find.text('Gần nhất trước'), findsOneWidget);
    expect(find.text('320 m'), findsOneWidget);
    expect(find.text('Công ty B · Chưa chấm'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Công trình 1: ')), findsOneWidget);

    await _tap(tester, '5 km');
    expect(find.text('3 công trình trong 5 km'), findsOneWidget);
    expect(find.text('1,3 km'), findsOneWidget);
    expect(find.text('Công ty B · Đã chấm'), findsOneWidget);

    await _tap(tester, 'Đã chấm');
    expect(find.text('1 công trình trong 5 km'), findsOneWidget);
    expect(repo.nearbyCalls.map((c) => c.$3), [1000, 5000, 5000]);

    await _tap(tester, '500 m');
    expect(find.text('0 công trình trong 500 m'), findsOneWidget);
    expect(
      find.text('Chưa có công trình trong 500 m. Thử bán kính lớn hơn.'),
      findsOneWidget,
    );
  });

  testWidgets('chọn công trình: Chỉ đường, Thẩm định rồi gắn Đã chấm', (
    tester,
  ) async {
    final repo = FakeAppraisalRepository();
    final opened = await _open(tester, repo);
    await _tap(tester, 'Định vị vị trí của tôi');
    await _tap(tester, 'Quét công trình trong 1 km');

    await _tap(tester, '12 Lê Lợi, Hải Châu');
    expect(find.text('Cách bạn'), findsOneWidget);
    expect(find.text('Phiếu'), findsOneWidget);
    expect(find.text('Chưa chấm'), findsOneWidget);

    await _tap(tester, 'Chỉ đường');
    expect(opened.single.path, '/maps/dir/');
    expect(opened.single.queryParameters['destination'], '16.05,108.2');

    await _tap(tester, 'Thẩm định');
    await _tap(tester, 'Lưu xong /appraisals/1');
    expect(find.text('Đã chấm'), findsWidgets);

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    expect(find.text('Gần nhất trước'), findsOneWidget);
    expect(find.text('Công ty B · Đã chấm'), findsOneWidget);
  });

  testWidgets('chữ to 1.3, giao diện tối, rộng 360: không tràn', (
    tester,
  ) async {
    await _open(tester, FakeAppraisalRepository(), textScale: 1.3, dark: true);
    await _tap(tester, 'Định vị vị trí của tôi');
    await _tap(tester, 'Quét công trình trong 1 km');
    await _tap(tester, '5 km');
    expect(find.text('3 công trình trong 5 km'), findsOneWidget);
    await tester.tap(find.text('12 Lê Lợi, Hải Châu').last);
    await tester.pumpAndSettle();
    expect(find.text('Chỉ đường'), findsOneWidget);
    expect(find.text('2 km'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chưa bật định vị: Để sau về thẻ ban đầu', (tester) async {
    await _open(
      tester,
      FakeAppraisalRepository(),
      location: const FakeLocationService(
        LocationResult.failed(LocationProblem.off),
        false,
      ),
    );
    await _tap(tester, 'Định vị vị trí của tôi');

    expect(find.text('Chưa bật định vị'), findsOneWidget);
    expect(find.text('Mở Cài đặt'), findsOneWidget);
    await _tap(tester, 'Để sau');
    expect(find.text('Tìm công trình quanh bạn'), findsOneWidget);
  });
}
