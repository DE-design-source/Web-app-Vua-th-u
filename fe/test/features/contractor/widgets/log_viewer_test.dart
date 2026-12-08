import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/widgets/log_viewer.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('nút ảnh trước / sau đổi ảnh, hiện thông tin nhật ký', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final photos = [
      for (var i = 0; i < 3; i++) AppPhotoSource('http://test/$i', const {}),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: LogViewer(
          photos: photos,
          thumbs: photos,
          start: 0,
          subtitle: 'Biệt thự Bình Chánh · 22/11',
          info: const LogViewerInfo(
            gps: true,
            when: 'Chủ Nhật, 22/11/2026 · 08:19',
            place: '23 Trần Bạch Đằng',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('Biệt thự Bình Chánh · 22/11'), findsOneWidget);
    expect(find.text('Có GPS'), findsOneWidget);
    expect(find.text('Chủ Nhật, 22/11/2026 · 08:19'), findsOneWidget);
    expect(find.text('23 Trần Bạch Đằng'), findsOneWidget);
    expect(find.byTooltip('Ảnh trước'), findsNothing);

    await tester.tap(find.byTooltip('Ảnh tiếp theo'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.byTooltip('Ảnh trước'), findsOneWidget);

    await tester.tap(find.byTooltip('Ảnh trước'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
  });
}
