import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 10:00 ngày 05/12/2026 giờ Việt Nam.
DateTime homeNow() => DateTime.utc(2026, 12, 5, 3);

/// Mở [page] ở bề rộng 360, cỡ chữ 1.3; route được đẩy ghi vào [pushed].
Future<void> pumpHomePage(
  WidgetTester tester,
  Widget page, {
  required List<String> pushed,
  Object? Function(String name)? result,
  double height = 2400,
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(360, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child ?? const SizedBox.shrink(),
      ),
      home: page,
      onGenerateRoute: (settings) {
        final name = settings.name ?? '';
        pushed.add(name);
        return MaterialPageRoute<Object?>(
          settings: settings,
          builder: (context) => AppPage(
            title: 'Trang $name',
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context, result?.call(name)),
                child: const Text('Quay lại'),
              ),
            ),
          ),
        );
      },
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Bấm Quay lại ở trang giả rồi chờ trang chủ tải lại.
Future<void> popStub(WidgetTester tester) async {
  await tester.tap(find.text('Quay lại'));
  await tester.pumpAndSettle();
}
