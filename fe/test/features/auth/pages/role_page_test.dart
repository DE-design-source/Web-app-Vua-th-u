import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/pages/role_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<List<String>> _open(WidgetTester tester, {String name = ''}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final pushed = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: RolePage(phone: '0912345678', name: name),
      onGenerateRoute: (settings) {
        pushed.add(
          '${settings.name} ${switch (settings.arguments) {
            RegisterArgs(:final phone, :final name) when name.isNotEmpty => '$phone $name',
            RegisterArgs(:final phone) => phone,
            final other => other,
          }}',
        );
        return MaterialPageRoute<void>(builder: (_) => const SizedBox());
      },
    ),
  );
  await tester.pumpAndSettle();
  return pushed;
}

void main() {
  testWidgets(
    'bước 1/2: ba vai trò như thiết kế, chưa chọn thì chưa tiếp tục được',
    (tester) async {
      final pushed = await _open(tester);
      expect(find.text('Bước 1/2'), findsOneWidget);
      expect(find.text('Bạn dùng Vua Thầu với vai trò nào?'), findsOneWidget);
      expect(find.text('Doanh nghiệp'), findsOneWidget);
      expect(find.text('Cộng tác viên'), findsOneWidget);
      expect(find.text('Cá nhân'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Cá nhân')).dy,
        lessThan(tester.getTopLeft(find.text('Doanh nghiệp')).dy),
      );
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();
      expect(pushed, isEmpty);
    },
  );

  testWidgets('Doanh nghiệp: sang hồ sơ nhà thầu kèm SĐT', (tester) async {
    final pushed = await _open(tester);
    await tester.tap(find.text('Doanh nghiệp'));
    await tester.pump();
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(pushed, ['${AppRoutes.registerContractor} 0912345678']);
  });

  testWidgets('Cá nhân: sang màn thông tin cá nhân kèm SĐT', (tester) async {
    final pushed = await _open(tester);
    await tester.tap(find.text('Cá nhân'));
    await tester.pump();
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(pushed, ['${AppRoutes.registerPersonal} 0912345678']);
  });

  testWidgets('Cộng tác viên: sang đăng ký CTV kèm SĐT', (tester) async {
    final pushed = await _open(tester);
    await tester.tap(find.text('Cộng tác viên'));
    await tester.pump();
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(pushed, ['${AppRoutes.register} 0912345678']);
  });

  testWidgets('có tên từ tài khoản vai trò khác: chuyển tiếp tên', (
    tester,
  ) async {
    final pushed = await _open(tester, name: 'Anh Hai');
    await tester.tap(find.text('Doanh nghiệp'));
    await tester.pump();
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(pushed, ['${AppRoutes.registerContractor} 0912345678 Anh Hai']);
  });

  testWidgets('bấm nhanh hai lần Tiếp tục: chỉ mở một trang', (tester) async {
    final pushed = await _open(tester);
    await tester.tap(find.text('Cộng tác viên'));
    await tester.pump();
    await tester.tap(find.text('Tiếp tục'));
    await tester.tap(find.text('Tiếp tục'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(pushed, ['${AppRoutes.register} 0912345678']);
  });

  testWidgets('không hứa đổi vai trò trong Cài đặt', (tester) async {
    await _open(tester);
    expect(find.textContaining('Cài đặt'), findsNothing);
  });

  testWidgets('không tràn ở 360 khi cỡ chữ 1.3', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester);
    expect(tester.takeException(), isNull);
  });
}
