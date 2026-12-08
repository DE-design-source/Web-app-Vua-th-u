import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/guest_settings_controller.dart';
import 'package:buildmap/features/auth/pages/guest_settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_capture_settings_store.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeCaptureSettingsStore store, {
  bool canSave = true,
  VoidCallback? onLogin,
  VoidCallback? onRegister,
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: GuestSettingsPage(
        controller: GuestSettingsController(store, canSaveToDevice: canSave),
        onLogin: onLogin ?? () {},
        onRegister: onRegister ?? () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('chưa đăng nhập: mời đăng nhập, đăng ký', (tester) async {
    var login = 0;
    var register = 0;
    await _pump(
      tester,
      FakeCaptureSettingsStore(),
      onLogin: () => login++,
      onRegister: () => register++,
    );
    expect(find.text('Cài đặt hồ sơ'), findsOneWidget);
    expect(find.text('Bạn chưa đăng nhập'), findsOneWidget);
    expect(
      find.text(
        'Đăng nhập để nhận được các tính năng vượt trội từ Vua Thầu Map',
      ),
      findsOneWidget,
    );
    expect(find.text('ẢNH & THƯƠNG HIỆU'), findsOneWidget);
    expect(find.textContaining('Vua Thầu Map · phiên bản'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Lưới căn khung')).dy,
      lessThan(tester.getTopLeft(find.text('Lưu ảnh vào máy')).dy),
    );

    await tester.tap(find.text('Đăng nhập'));
    await tester.tap(find.text('Đăng ký'));
    expect(login, 1);
    expect(register, 1);
  });

  testWidgets('bật / tắt lưới và lưu ảnh vào máy', (tester) async {
    final store = FakeCaptureSettingsStore();
    await _pump(tester, store);

    await tester.tap(find.text('Lưới căn khung'));
    await tester.tap(find.text('Lưu ảnh vào máy'));
    await tester.pumpAndSettle();
    expect(store.grid, isTrue);
    expect(store.saveToDevice, isFalse);
  });

  testWidgets('web: không có dòng lưu ảnh vào máy', (tester) async {
    await _pump(tester, FakeCaptureSettingsStore(), canSave: false);
    expect(find.text('Lưu ảnh vào máy'), findsNothing);
    expect(find.text('Lưới căn khung'), findsOneWidget);
  });
}
