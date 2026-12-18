import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/layout/phone_frame.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<double> widthSeen(
    WidgetTester tester,
    Size screen, {
    bool web = true,
  }) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late double seen;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => PhoneFrame(web: web, child: child!),
        home: Builder(
          builder: (context) {
            seen = MediaQuery.sizeOf(context).width;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    return seen;
  }

  testWidgets('máy tính: app trong khung bề ngang điện thoại', (tester) async {
    expect(await widthSeen(tester, const Size(1440, 900)), PhoneFrame.width);
  });

  testWidgets('điện thoại: giữ đầy màn hình', (tester) async {
    expect(await widthSeen(tester, const Size(390, 844)), 390);
  });

  testWidgets('app cài trên máy (không phải web): giữ nguyên', (tester) async {
    expect(await widthSeen(tester, const Size(1280, 800), web: false), 1280);
  });
}
