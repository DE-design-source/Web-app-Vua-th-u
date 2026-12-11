import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/photo_check_controller.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:buildmap/features/dossier/widgets/capture_stamp.dart';
import 'package:buildmap/features/dossier/widgets/capture_top_bar.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_dossier_repository.dart';
import '../fake_photo_check_repository.dart';

/// Mở màn chụp (máy test không có máy ảnh) đè lên trang gốc; [results] nhận giá trị trả về.
Future<CaptureController> _open(
  WidgetTester tester, {
  FakeDossierRepository? repository,
  LocationService location = const FakeLocationService(),
  List<Object?>? results,
  ThemeData? theme,
  Future<bool> Function(BuildContext context)? ensureSignedIn,
  bool isWeb = false,
  Future<List<CameraDescription>> Function()? listCameras,
  AppShellBarBuilder? navBar,
  PhotoChecks? checks,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = CaptureController(
    repository: repository ?? FakeDossierRepository(),
    location: location,
    maxPhotos: 20,
    minPhotos: 5,
    maxVideos: 5,
    checks: checks,
  );
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      theme: theme ?? AppTheme.light,
      home: const SizedBox.shrink(),
    ),
  );
  final route = navigator.currentState?.push(
    MaterialPageRoute<Object?>(
      builder: (_) => CapturePage(
        controller: controller,
        ensureSignedIn: ensureSignedIn,
        isWeb: isWeb,
        listCameras: listCameras ?? availableCameras,
        navBar: navBar,
      ),
    ),
  );
  unawaited(route?.then((value) => results?.add(value)));
  await _settle(tester);
  return controller;
}

/// Đồng hồ trên khung ngắm chạy mỗi giây nên không chờ được "đứng yên": chạy đủ khung hình rồi dừng.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    // Mở máy ảnh đi qua kênh nền tảng thật, ngoài đồng hồ giả của test.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Bấm Xong rồi bấm nút tải lên ở màn xác nhận.
Future<void> _upload(WidgetTester tester, String label) async {
  await tester.tap(find.textContaining('Xong ·'));
  await _settle(tester);
  await tester.tap(find.text(label));
  await _settle(tester);
}

List<ShotModel> _shots(int count) => [
  for (var i = 0; i < count; i++)
    ShotModel(name: '$i.jpg', bytes: Uint8List.fromList([i])),
];

const _navTabs = [
  AppTab(
    label: 'Trang chủ',
    icon: AppIcons.dossier,
    activeIcon: AppIcons.dossier,
  ),
  AppTab(label: 'Dự án', icon: AppIcons.stage, activeIcon: AppIcons.stage),
  AppTab(
    label: 'Khám phá',
    icon: AppIcons.explore,
    activeIcon: AppIcons.explore,
  ),
  AppTab(label: 'Bản đồ', icon: AppIcons.map, activeIcon: AppIcons.map),
];

Widget _navBar(AppShellCenter center, ValueChanged<int> onTab) =>
    AppShellBar(tabs: _navTabs, index: null, onChanged: onTab, center: center);

void main() {
  testWidgets(
    'có thanh tab: không nút Đóng, nút giữa là nút chụp, bấm tab thì rời màn',
    (tester) async {
      final results = <Object?>[];
      await _open(tester, results: results, navBar: _navBar);
      expect(find.byTooltip('Đóng'), findsNothing);
      expect(find.text('Khám phá'), findsOneWidget);
      // Máy test không có máy ảnh: nút chụp ở giữa thanh tab bị khoá.
      expect(
        tester.getSemantics(find.bySemanticsLabel('Chụp ảnh')),
        isSemantics(
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      await tester.tap(find.text('Khám phá'));
      await _settle(tester);
      expect(
        results.single,
        isA<AppShellExit>().having((e) => e.index, 'tab', 2),
      );
    },
  );

  testWidgets('không có máy ảnh: vẫn chọn được ảnh, 0/5 ảnh, Xong bị khoá', (
    tester,
  ) async {
    final repository = FakeDossierRepository();
    await _open(tester, repository: repository);
    expect(find.text('Chưa dùng được máy ảnh'), findsOneWidget);
    expect(find.text('Chọn ảnh từ máy'), findsOneWidget);
    expect(find.byTooltip('Chọn ảnh từ máy'), findsOneWidget);
    expect(find.text('0/5 ảnh'), findsOneWidget);
    expect(find.text('GPS ±6m'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Xong')),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    await tester.tap(find.text('Xong'));
    await _settle(tester);
    expect(repository.calls, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('web: máy ảnh lỗi thì mời bấm Mở máy ảnh và mở lại', (
    tester,
  ) async {
    var calls = 0;
    await _open(
      tester,
      isWeb: true,
      listCameras: () async {
        calls++;
        throw CameraException('NotReadableError', 'busy');
      },
    );
    expect(calls, 1);
    expect(find.text('Chưa dùng được máy ảnh'), findsOneWidget);
    expect(find.text('Mở máy ảnh'), findsOneWidget);
    expect(find.text('GPS ±6m'), findsOneWidget);
    expect(find.byTooltip('Chọn ảnh từ máy'), findsOneWidget);
    await tester.tap(find.text('Mở máy ảnh'));
    await _settle(tester);
    expect(calls, 2);
    expect(find.text('Mở máy ảnh'), findsOneWidget);
  });

  testWidgets('máy thật: máy ảnh lỗi vẫn mời chọn ảnh từ máy', (tester) async {
    await _open(
      tester,
      listCameras: () async =>
          throw CameraException('CameraAccessDenied', 'denied'),
    );
    expect(find.text('Chọn ảnh từ máy'), findsOneWidget);
    expect(find.text('Mở máy ảnh'), findsNothing);
  });

  testWidgets('chặn vị trí: chấm đỏ và dải nhắc bật quyền', (tester) async {
    await _open(
      tester,
      location: const FakeLocationService(
        LocationResult.failed(LocationProblem.deniedForever),
      ),
      theme: AppTheme.dark,
    );
    expect(find.text('Chưa cho phép Vị trí'), findsOneWidget);
    expect(find.text(CaptureTopBar.blockedMessage), findsOneWidget);
  });

  testWidgets(
    'có ảnh: Xong mở màn xác nhận, Tải lên rồi sang báo cáo cho khách, Bỏ qua trả về mã hồ sơ',
    (tester) async {
      final repository = FakeDossierRepository();
      final results = <Object?>[];
      final controller = await _open(
        tester,
        repository: repository,
        results: results,
      );
      controller.addPicked(_shots(2));
      await _settle(tester);
      expect(find.text('2/5 ảnh'), findsOneWidget);
      await tester.tap(find.textContaining('Xong ·'));
      await _settle(tester);
      expect(find.text('2 ảnh vừa chụp'), findsOneWidget);
      expect(find.text('Cần ít nhất 5 ảnh, còn thiếu 3'), findsOneWidget);
      expect(find.text('ẢNH ĐÃ CHỤP · 2'), findsOneWidget);
      expect(find.text('Chụp thêm'), findsOneWidget);
      expect(repository.calls, isEmpty);
      await tester.tap(find.text('Tải lên 2 ảnh'));
      await _settle(tester);
      expect(repository.calls, ['create 2', 'detail']);
      expect(find.text('Báo cáo cho khách hàng'), findsOneWidget);
      expect(
        find.text(
          'Đã tải ảnh lên hồ sơ HS-00012\n'
          'Gửi cập nhật cho chủ nhà qua Zalo, hoặc bấm Bỏ qua.',
        ),
        findsOneWidget,
      );
      expect(results, isEmpty);
      await tester.tap(find.text('Bỏ qua'));
      await _settle(tester);
      expect(results, [12]);
    },
  );

  testWidgets(
    'AI kiểm ảnh vừa chụp: báo trên khung ngắm, ảnh chưa đạt "chụp lại?" thì bỏ và về máy ảnh',
    (tester) async {
      final checker = FakePhotoCheckRepository()
        ..problems['camera_2.png'] = ['Ảnh mờ'];
      final controller = await _open(tester, checks: PhotoChecks(checker));
      final at = DateTime(2026, 12, 11, 9);
      controller
        ..addShot('camera_1.png', Uint8List.fromList([1]), at)
        ..addShot('camera_2.png', Uint8List.fromList([2]), at);
      await _settle(tester);
      expect(checker.checked, ['camera_1.png', 'camera_2.png']);
      expect(find.text('Ảnh 2 · Ảnh mờ'), findsOneWidget);
      await tester.tap(find.textContaining('Xong ·'));
      await _settle(tester);
      expect(find.text('AI: 1 đạt · 1 chưa đạt'), findsOneWidget);
      expect(find.text('Ảnh mờ · chụp lại?'), findsOneWidget);
      await tester.tap(find.text('Ảnh mờ · chụp lại?'));
      await _settle(tester);
      expect(controller.shots.map((s) => s.name), ['camera_1.png']);
      expect(find.text('1/5 ảnh'), findsOneWidget);
    },
  );

  testWidgets('màn xác nhận: Chụp tiếp về máy ảnh, bỏ hết ảnh cũng về', (
    tester,
  ) async {
    final controller = await _open(tester);
    controller.addPicked(_shots(1));
    await _settle(tester);
    await tester.tap(find.textContaining('Xong ·'));
    await _settle(tester);
    await tester.tap(find.text('Chụp tiếp'));
    await _settle(tester);
    expect(find.text('1/5 ảnh'), findsOneWidget);
    await tester.tap(find.textContaining('Xong ·'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('Bỏ ảnh 1'));
    await _settle(tester);
    expect(controller.shots, isEmpty);
    expect(find.text('0/5 ảnh'), findsOneWidget);
  });

  testWidgets('khách chưa đăng nhập: Xong không tải, ảnh còn nguyên', (
    tester,
  ) async {
    final repository = FakeDossierRepository();
    final results = <Object?>[];
    var asked = 0;
    final controller = await _open(
      tester,
      repository: repository,
      results: results,
      ensureSignedIn: (_) async {
        asked++;
        return false;
      },
    );
    controller.addPicked(_shots(2));
    await _settle(tester);
    await _upload(tester, 'Tải lên 2 ảnh');
    expect(asked, 1);
    expect(repository.calls, isEmpty);
    expect(controller.shots, hasLength(2));
    expect(results, isEmpty);
  });

  testWidgets('khách đăng nhập xong: tải ảnh đang giữ', (tester) async {
    final repository = FakeDossierRepository();
    final results = <Object?>[];
    final controller = await _open(
      tester,
      repository: repository,
      results: results,
      ensureSignedIn: (_) async => true,
    );
    controller.addPicked(_shots(2));
    await _settle(tester);
    await _upload(tester, 'Tải lên 2 ảnh');
    expect(repository.calls, ['create 2', 'detail']);
    await tester.tap(find.text('Bỏ qua'));
    await _settle(tester);
    expect(results, [12]);
  });

  testWidgets('thoát khi còn ảnh chưa tải phải hỏi lại', (tester) async {
    final results = <Object?>[];
    final controller = await _open(tester, results: results);
    controller.addPicked(_shots(1));
    await _settle(tester);
    await tester.tap(find.byTooltip('Đóng'));
    await _settle(tester);
    expect(find.text('Bỏ 1 ảnh chưa tải?'), findsOneWidget);
    await tester.tap(find.text('Bỏ và thoát'));
    await _settle(tester);
    expect(results, [null]);
  });

  test('dòng in lên ảnh: chưa có vị trí thì ghi rõ', () {
    final controller = CaptureController(
      repository: FakeDossierRepository(),
      location: const FakeLocationService(),
      maxPhotos: 20,
      minPhotos: 5,
      maxVideos: 5,
    );
    final lines = captureStampLines(controller, DateTime(2026, 12, 2, 11, 53));
    expect(lines, ['Thứ Tư, 02 Tháng 12, 2026 11:53', 'Chưa có vị trí']);
  });

  test('dòng in lên ảnh: giờ, địa chỉ rồi mới tới toạ độ', () {
    final controller = CaptureController(
      repository: FakeDossierRepository(),
      location: const FakeLocationService(),
      maxPhotos: 20,
      minPhotos: 5,
      maxVideos: 5,
    )..address = '12 Lê Lợi, Đà Nẵng';
    final lines = captureStampLines(controller, DateTime(2026, 12, 2, 11, 53));
    expect(lines, [
      'Thứ Tư, 02 Tháng 12, 2026 11:53',
      '12 Lê Lợi, Đà Nẵng',
      'Chưa có vị trí',
    ]);
  });

  test('chữ trên khung ngắm', () {
    expect(
      captureClockText(DateTime(2026, 12, 2, 11, 53)),
      'Thứ Tư, 02 Tháng 12, 2026 11:53',
    );
    expect(
      captureCoordText(
        const DevicePosition(lat: 10.778767, lng: 106.713148, accuracy: 5),
      ),
      '10.778767°N, 106.713148°E',
    );
    expect(captureElapsedText(const Duration(minutes: 2, seconds: 5)), '02:05');
    expect(appCameraZoomText(0.5), '.5');
    expect(appCameraZoomText(1, selected: true), '1x');
    expect(appCameraZoomText(10), '10');
  });
}
