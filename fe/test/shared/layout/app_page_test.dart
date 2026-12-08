import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _open(WidgetTester tester, {required bool band}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: AppPage(
        title: 'Dự án',
        subtitle: 'Hồ sơ năng lực của bạn',
        showLogo: true,
        band: band,
        body: const Center(child: Text('Nội dung')),
      ),
    ),
  );
}

int _gradients(WidgetTester tester) =>
    tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)).where((box) {
      final d = box.decoration;
      return d is BoxDecoration && d.gradient != null;
    }).length;

void main() {
  testWidgets('trang gốc của tab: icon app, tiêu đề, phụ đề', (tester) async {
    await _open(tester, band: false);
    expect(find.bySemanticsLabel('Vua Thầu Map'), findsOneWidget);
    expect(find.text('Dự án'), findsOneWidget);
    expect(find.text('Hồ sơ năng lực của bạn'), findsOneWidget);
    expect(find.text('Nội dung'), findsOneWidget);
    expect(_gradients(tester), 1);
  });

  testWidgets('band: thêm dải xanh dưới đầu trang cho thẻ đè lên', (
    tester,
  ) async {
    await _open(tester, band: true);
    expect(_gradients(tester), 2);
    expect(find.text('Nội dung'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
