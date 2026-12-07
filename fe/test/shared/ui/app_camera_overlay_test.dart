import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.dark,
  home: Material(child: child),
);

Finder _buttonIcon(IconData icon) =>
    find.descendant(of: find.byType(AppButton), matching: find.byIcon(icon));

void main() {
  testWidgets('nút mặc định dùng icon chọn ảnh từ máy', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        AppCameraNotice(
          title: 'Chưa dùng được máy ảnh',
          message: 'Không mở được máy ảnh.',
          actionLabel: 'Chọn ảnh từ máy',
          onAction: () => taps++,
        ),
      ),
    );
    expect(find.text('Chưa dùng được máy ảnh'), findsOneWidget);
    expect(_buttonIcon(AppCameraIcons.gallery), findsOneWidget);
    await tester.tap(find.text('Chọn ảnh từ máy'));
    expect(taps, 1);
  });

  testWidgets('nút hiện icon được truyền vào', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        AppCameraNotice(
          title: 'Chưa dùng được máy ảnh',
          message: 'Bấm Mở máy ảnh để thử lại.',
          actionLabel: 'Mở máy ảnh',
          icon: AppCameraIcons.shutter,
          onAction: () => taps++,
        ),
      ),
    );
    expect(_buttonIcon(AppCameraIcons.shutter), findsOneWidget);
    expect(_buttonIcon(AppCameraIcons.gallery), findsNothing);
    await tester.tap(find.text('Mở máy ảnh'));
    expect(taps, 1);
  });
}
