import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/features/auth/pages/guest_settings_page.dart';
import 'package:buildmap/features/auth/pages/login_page.dart';
import 'package:buildmap/features/auth/widgets/sign_in_required_sheet.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../features/contractor/fake_gallery_saver.dart';
import '../support/fake_capture_settings_store.dart';
import '../support/fakes.dart';

/// Khung ngắm có hiệu ứng lặp nên không chờ settle được khi máy ảnh đang mở.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('khách ở màn chụp: nút User mở cài đặt, mời đăng nhập', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = FakeServer()
      ..on('GET /config', configJson)
      ..on('GET /public/map', {
        'points': <Object?>[],
        'provinces': <Object?>[],
        'stale_days': 90,
      });
    final settings = FakeCaptureSettingsStore();
    await tester.pumpWidget(
      BuildMapApp(
        deps: AppDeps(
          api: server.client(),
          store: FakeSessionStore(),
          location: const FakeLocationService(),
          captureSettings: settings,
          gallery: FakeGallerySaver(),
        ),
      ),
    );
    await _pumpFrames(tester);
    expect(find.byType(CapturePage), findsOneWidget);

    await tester.tap(find.byTooltip('Tài khoản và cài đặt'));
    await _pumpFrames(tester);
    expect(find.byType(GuestSettingsPage), findsOneWidget);
    expect(find.text('Bạn chưa đăng nhập'), findsOneWidget);

    await tester.tap(find.text('Lưới căn khung'));
    await _pumpFrames(tester);
    expect(settings.grid, isTrue);

    await tester.tap(find.text('Đăng nhập'));
    await _pumpFrames(tester);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets(
    'khách bấm Logo trên ảnh: mời đăng nhập, Đăng nhập mở màn đăng nhập',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = FakeServer()
        ..on('GET /config', configJson)
        ..on('GET /public/map', {
          'points': <Object?>[],
          'provinces': <Object?>[],
          'stale_days': 90,
        });
      await tester.pumpWidget(
        BuildMapApp(
          deps: AppDeps(
            api: server.client(),
            store: FakeSessionStore(),
            location: const FakeLocationService(),
            captureSettings: FakeCaptureSettingsStore(),
            gallery: FakeGallerySaver(),
          ),
        ),
      );
      await _pumpFrames(tester);
      await tester.tap(find.byTooltip('Tài khoản và cài đặt'));
      await _pumpFrames(tester);

      await tester.tap(find.text('Logo trên ảnh'));
      await _pumpFrames(tester);
      final sheet = find.byType(SignInRequiredSheet);
      expect(sheet, findsOneWidget);
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Đăng nhập')),
      );
      await _pumpFrames(tester);
      expect(find.byType(LoginPage), findsOneWidget);
    },
  );
}
