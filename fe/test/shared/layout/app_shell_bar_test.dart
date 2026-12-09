import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _tabs = [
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

Future<List<String>> _open(
  WidgetTester tester, {
  VoidCallback? onCenter,
}) async {
  final taps = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        bottomNavigationBar: AppShellBar(
          tabs: _tabs,
          index: null,
          onChanged: (i) => taps.add('tab $i'),
          center: AppShellCenter(
            label: 'Chụp ảnh',
            icon: AppIcons.camera,
            onTap: onCenter,
            selected: true,
          ),
        ),
      ),
    ),
  );
  return taps;
}

void main() {
  testWidgets('đang ở màn chụp: nút giữa được chọn, bấm tab thì báo tab', (
    tester,
  ) async {
    final taps = await _open(tester, onCenter: () {});
    expect(
      tester.getSemantics(find.bySemanticsLabel('Chụp ảnh')),
      isSemantics(
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Khám phá')),
      isSemantics(isButton: true, hasSelectedState: true, isSelected: false),
    );
    await tester.tap(find.text('Khám phá'));
    expect(taps, ['tab 2']);
  });

  testWidgets('nút giữa khoá khi chưa chụp được', (tester) async {
    await _open(tester);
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
  });
}
