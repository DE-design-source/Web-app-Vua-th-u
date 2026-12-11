import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('thông báo hiện giữa màn hình, không chặn chạm, tự ẩn', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => SizedBox.expand(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  taps++;
                  showAppSnackBar(context, 'Đã lưu.');
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(tester.getCenter(find.byType(Scaffold)));
    await tester.pump(const Duration(milliseconds: 300));
    final notice = find.text('Đã lưu.');
    expect(notice, findsOneWidget);
    final screen = tester.getCenter(find.byType(Scaffold));
    expect((tester.getCenter(notice).dy - screen.dy).abs(), lessThan(40));

    await tester.tapAt(screen);
    expect(taps, 2);
    await tester.pump(const Duration(milliseconds: 300));
    expect(notice, findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(notice, findsNothing);
  });
}
