import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/layout/app_shell.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

AppTab _tab(String label) => AppTab(
  label: label,
  icon: AppIcons.dossier,
  activeIcon: AppIcons.dossierActive,
  page: Center(child: Text('Trang $label')),
);

Future<List<String>> _open(
  WidgetTester tester,
  List<String> labels, {
  int index = 0,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final taps = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: AppShell(
        index: index,
        onChanged: (i) => taps.add('tab $i'),
        centerLabel: 'Chụp hình',
        centerIcon: AppIcons.camera,
        onCenter: () => taps.add('giữa'),
        tabs: [for (final l in labels) _tab(l)],
      ),
    ),
  );
  return taps;
}

double _x(WidgetTester tester, String text) =>
    tester.getCenter(find.text(text)).dx;

void main() {
  testWidgets('2 tab: tab 0, nút giữa, tab 1', (tester) async {
    final taps = await _open(tester, ['Hồ sơ', 'Bản đồ']);
    expect(_x(tester, 'Hồ sơ'), lessThan(_x(tester, 'Chụp hình')));
    expect(_x(tester, 'Chụp hình'), lessThan(_x(tester, 'Bản đồ')));
    expect(find.text('Trang Hồ sơ'), findsOneWidget);
    await tester.tap(find.text('Bản đồ'));
    await tester.tap(find.text('Chụp hình'));
    expect(taps, ['tab 1', 'giữa']);
  });

  testWidgets('4 tab: hai tab trái, nút giữa, hai tab phải', (tester) async {
    const labels = ['Trang chủ', 'Dự án', 'Khám phá', 'Tài khoản'];
    final taps = await _open(tester, labels, index: 2);
    final order = ['Trang chủ', 'Dự án', 'Chụp hình', 'Khám phá', 'Tài khoản'];
    for (var i = 1; i < order.length; i++) {
      expect(_x(tester, order[i - 1]), lessThan(_x(tester, order[i])));
    }
    expect(find.text('Trang Khám phá'), findsOneWidget);
    for (final l in labels) {
      await tester.tap(find.text(l));
    }
    expect(taps, ['tab 0', 'tab 1', 'tab 2', 'tab 3']);
  });

  testWidgets('4 tab không tràn ở 360 khi cỡ chữ 1.3', (tester) async {
    await _open(tester, [
      'Trang chủ',
      'Dự án',
      'Khám phá',
      'Tài khoản',
    ], textScale: 1.3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('back Android ở tab khác tab đầu: về tab đầu, chưa thoát', (
    tester,
  ) async {
    final taps = await _open(tester, ['A', 'B'], index: 1);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(taps, ['tab 0']);
    expect(find.text('Trang B'), findsOneWidget);
  });
}
