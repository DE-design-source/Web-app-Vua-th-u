import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_notice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// App có [AppNoticeHost] như app thật; nút bấm gọi [onPressed] với context của trang.
Future<void> _pump(
  WidgetTester tester,
  void Function(BuildContext context) onPressed,
) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light,
    builder: (context, child) =>
        AppNoticeHost(child: child ?? const SizedBox()),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => onPressed(context),
            child: const Text('Làm'),
          ),
        ),
        bottomNavigationBar: const SizedBox(height: 80, child: Text('Thanh')),
      ),
    ),
  ),
);

void main() {
  testWidgets('báo thành công hiện ở mép trên, có icon đúng loại', (
    tester,
  ) async {
    await _pump(tester, (context) => showAppSuccess(context, 'Đã lưu.'));
    await tester.tap(find.text('Làm'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Đã lưu.'), findsOneWidget);
    expect(find.byIcon(AppIcons.check), findsOneWidget);
    // Nằm nửa trên màn, không bị thanh dưới che.
    expect(tester.getTopLeft(find.text('Đã lưu.')).dy, lessThan(200));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('báo lỗi dùng icon cảnh báo, tự tắt sau vài giây', (
    tester,
  ) async {
    await _pump(tester, (context) => showAppError(context, 'Mất mạng.'));
    await tester.tap(find.text('Làm'));
    await tester.pump();
    expect(find.text('Mất mạng.'), findsOneWidget);
    expect(find.byIcon(AppIcons.warning), findsOneWidget);

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Mất mạng.'), findsNothing);
  });

  testWidgets('câu báo không che thanh tiêu đề, không chặn bấm bên dưới', (
    tester,
  ) async {
    var taps = 0;
    await _pump(tester, (context) {
      taps++;
      showAppSnackBar(context, 'Thông tin.');
    });
    await tester.tap(find.text('Làm'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Thông tin.')).dy,
      greaterThan(AppSize.header),
    );
    await tester.tap(find.text('Làm'));
    expect(taps, 2);
  });

  testWidgets('câu báo nổi trên bảng trượt và còn khi đóng trang', (
    tester,
  ) async {
    await _pump(
      tester,
      (context) => showAppBottomSheet<void>(
        context,
        builder: (sheet) => TextButton(
          onPressed: () {
            showAppSuccess(sheet, 'Đã chép link.');
            Navigator.pop(sheet);
          },
          child: const Text('Chép'),
        ),
      ),
    );
    await tester.tap(find.text('Làm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chép'));
    await tester.pumpAndSettle();
    expect(find.text('Chép'), findsNothing);
    expect(find.text('Đã chép link.'), findsOneWidget);
  });

  testWidgets('không có host (kể cả không có Scaffold) vẫn hiện rồi tự tắt', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppError(context, 'Lỗi.'),
            child: const Text('Làm'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Làm'));
    await tester.pump();
    expect(find.widgetWithText(AppNoticeBanner, 'Lỗi.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Lỗi.'), findsNothing);
  });
}
