import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/appraisal/appraisal_detail_controller.dart';
import 'package:buildmap/features/appraisal/pages/appraisal_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_appraisal_repository.dart';

Future<void> _open(
  WidgetTester tester,
  FakeAppraisalRepository repo, {
  Future<void> Function(BuildContext context, int id)? capture,
}) async {
  tester.view.physicalSize = const Size(360, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: AppraisalPage(
        controller: AppraisalDetailController(repo, 7),
        repository: repo,
        capture: capture,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'trang thẩm định công trình: chụp ảnh thẩm định, quay lại thì thấy ảnh vừa chụp',
    (tester) async {
      final repo = FakeAppraisalRepository();
      final opened = <int>[];
      await _open(
        tester,
        repo,
        capture: (context, id) async {
          opened.add(id);
          repo.appraiserPhotos = [
            {'id': 501, 'time': '2026-12-30 09:00', 'lat': 16.05, 'lng': 108.2},
          ];
        },
      );
      expect(find.text('Ảnh thẩm định'), findsOneWidget);
      expect(find.text('0 ảnh'), findsOneWidget);

      await tester.tap(find.text('Chụp ảnh thẩm định'));
      await tester.pumpAndSettle();

      expect(opened, [7]);
      expect(find.text('1 ảnh'), findsOneWidget);
    },
  );

  testWidgets('không có quyền chụp và chưa có ảnh thẩm định: ẩn mục', (
    tester,
  ) async {
    await _open(tester, FakeAppraisalRepository());
    expect(find.text('Ảnh thẩm định'), findsNothing);
    expect(find.text('Chụp ảnh thẩm định'), findsNothing);
  });
}
