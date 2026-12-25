import 'package:buildmap/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Dựng [home] trong MaterialApp; route khác là trang trống, ghi tên vào [pushed].
Future<void> pumpSupport(
  WidgetTester tester,
  Widget home,
  List<String> pushed, {
  Size size = const Size(390, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: home,
      onGenerateRoute: (settings) {
        pushed.add(settings.name ?? '');
        return MaterialPageRoute<Object?>(
          settings: settings,
          builder: (_) => const SizedBox(),
        );
      },
    ),
  );
  await tester.pumpAndSettle();
}

/// Nhãn trạng thái hồ sơ giả: "cho_duyet" → "Chờ duyệt".
String fakeStatusLabel(String status) =>
    status == 'cho_duyet' ? 'Chờ duyệt' : status;
