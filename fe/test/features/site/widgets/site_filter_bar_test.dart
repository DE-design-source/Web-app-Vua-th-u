import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/site/site_map_controller.dart';
import 'package:buildmap/features/site/widgets/site_filter_bar.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_site_repository.dart';

Future<void> _open(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = SiteMapController(
    FakeSiteRepository(sampleSites),
    const FakeLocationService(),
  );
  addTearDown(controller.dispose);
  await controller.load();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: SiteFilterBar(controller: controller, dupDays: 30)),
    ),
  );
}

Rect _chip(WidgetTester tester, String label) =>
    tester.getRect(find.widgetWithText(AppFilterChip, label));

bool _clipped(WidgetTester tester, String label) =>
    tester.renderObject<RenderParagraph>(find.text(label)).didExceedMaxLines;

void main() {
  for (final width in [390.0, 360.0]) {
    for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
      testWidgets(
        'rộng ${width.toInt()}: kéo ngang (${kind.name}) thấy trọn chip Quá 30 ngày',
        (tester) async {
          await _open(tester, width);
          final first = _chip(tester, 'Tất cả');
          expect(first.left, greaterThan(0));
          for (final label in ['Tất cả', 'Của bạn', 'Chưa quá 30 ngày']) {
            expect(_clipped(tester, label), isFalse, reason: label);
          }
          expect(_clipped(tester, 'Quá 30 ngày'), isFalse);

          await tester.drag(
            find.byType(SingleChildScrollView),
            const Offset(-2000, 0),
            kind: kind,
          );
          await tester.pumpAndSettle();
          final last = _chip(tester, 'Quá 30 ngày');
          expect(last.left, greaterThanOrEqualTo(0));
          expect(last.right, lessThan(width));
          expect(width - last.right, greaterThan(0), reason: 'còn lề phải');
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
