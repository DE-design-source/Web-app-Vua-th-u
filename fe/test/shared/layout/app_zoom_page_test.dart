import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/layout/app_viewer_frame.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _scale(WidgetTester tester) => tester
    .widget<InteractiveViewer>(find.byType(InteractiveViewer))
    .transformationController!
    .value
    .getMaxScaleOnAxis();

/// Ba ảnh trong PageView như các màn xem ảnh: đang phóng thì khoá vuốt.
class _Viewer extends StatefulWidget {
  const _Viewer();

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  int index = 0;
  bool zoomed = false;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('Ảnh ${index + 1}'),
      Expanded(
        child: PageView.builder(
          itemCount: 3,
          physics: zoomed ? const NeverScrollableScrollPhysics() : null,
          onPageChanged: (i) => setState(() {
            index = i;
            zoomed = false;
          }),
          itemBuilder: (context, i) => AppZoomPage(
            onZoomChanged: (z) => setState(() => zoomed = z),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    ],
  );
}

Future<void> _doubleTap(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'chạm đúp phóng 2.5 lần tại chỗ chạm, chạm đúp lần nữa về vừa khung',
    (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AppZoomPage(
            onZoomChanged: changes.add,
            child: const SizedBox.expand(),
          ),
        ),
      );

      await _doubleTap(tester, const Offset(100, 200));
      expect(_scale(tester), closeTo(AppZoomPage.tapScale, 0.001));
      final m = tester
          .widget<InteractiveViewer>(find.byType(InteractiveViewer))
          .transformationController!
          .value;
      // điểm vừa chạm vẫn nằm đúng chỗ sau khi phóng
      final p = MatrixUtils.transformPoint(m, const Offset(100, 200));
      expect(p.dx, closeTo(100, 0.001));
      expect(p.dy, closeTo(200, 0.001));

      await _doubleTap(tester, const Offset(100, 200));
      expect(_scale(tester), closeTo(1, 0.001));
      expect(changes, [true, false]);
    },
  );

  testWidgets(
    'đang phóng thì vuốt không sang ảnh khác; về vừa khung thì vuốt được',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const _Viewer()),
      );
      final center = tester.getCenter(find.byType(PageView));

      await _doubleTap(tester, center);
      await tester.flingFrom(center, const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Ảnh 1'), findsOneWidget);

      await _doubleTap(tester, center);
      await tester.flingFrom(center, const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Ảnh 2'), findsOneWidget);
    },
  );
}
