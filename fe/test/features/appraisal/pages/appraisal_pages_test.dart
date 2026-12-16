import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/appraisal/appraisal_detail_controller.dart';
import 'package:buildmap/features/appraisal/appraisal_list_controller.dart';
import 'package:buildmap/features/appraisal/pages/appraisal_list_page.dart';
import 'package:buildmap/features/appraisal/pages/appraisal_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_appraisal_repository.dart';

/// Mở danh sách; route `/appraisals/<id>` dựng trang chấm thật với cùng máy chủ giả.
Future<void> _openList(
  WidgetTester tester,
  FakeAppraisalRepository repo,
) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: AppraisalListPage(
        controller: AppraisalListController(repo),
        repository: repo,
      ),
      onGenerateRoute: (settings) {
        final id = int.parse(Uri.parse(settings.name ?? '').pathSegments.last);
        return MaterialPageRoute<Object?>(
          settings: settings,
          builder: (_) => AppraisalPage(
            controller: AppraisalDetailController(repo, id),
            repository: repo,
          ),
        );
      },
    ),
  );
  await tester.pumpAndSettle();
}

Finder _star(int star, String label) => find.byTooltip('$star sao cho $label');

void main() {
  testWidgets('danh sách: thẻ công trình, số ảnh, tìm không thấy', (
    tester,
  ) async {
    final repo = FakeAppraisalRepository(total: 2);
    await _openList(tester, repo);

    expect(find.text('Thẩm định'), findsOneWidget);
    expect(find.text('2 công trình'), findsOneWidget);
    expect(find.text('12 Lê Lợi, Hải Châu'), findsNWidgets(2));
    expect(find.text('6 ảnh'), findsNWidgets(2));
    expect(find.textContaining('HS-00001 · Đà Nẵng'), findsOneWidget);
    expect(find.text('Đã chấm'), findsNothing);

    await tester.enterText(find.byType(TextField), '999');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Không tìm thấy công trình'), findsOneWidget);

    await tester.tap(find.text('Xem tất cả'));
    await tester.pumpAndSettle();
    expect(find.text('2 công trình'), findsOneWidget);
  });

  testWidgets('chấm sao, lưu, quay lại thì thẻ có nhãn Đã chấm', (
    tester,
  ) async {
    final repo = FakeAppraisalRepository(total: 1);
    await _openList(tester, repo);

    await tester.tap(find.text('12 Lê Lợi, Hải Châu'));
    await tester.pumpAndSettle();
    expect(find.text('HS-00001'), findsOneWidget);
    expect(find.text('2 ảnh'), findsOneWidget);
    expect(find.text('Vệ Sinh Công Trình'), findsNothing);
    expect(find.text('1. Vệ Sinh Công Trình'), findsOneWidget);
    expect(find.text('0/12 sao'), findsOneWidget);

    await tester.tap(_star(3, 'Vệ Sinh Công Trình'));
    await tester.pump();
    expect(find.text('3/4'), findsOneWidget);
    expect(find.text('3/12 sao'), findsOneWidget);

    await tester.tap(find.byTooltip('Bỏ chấm Vệ Sinh Công Trình'));
    await tester.pump();
    expect(find.text('0/12 sao'), findsOneWidget);

    await tester.tap(_star(2, 'Độ Nét Bê Tông'));
    await tester.enterText(find.byType(TextField), 'Che chắn tốt');
    await tester.tap(find.text('Lưu thẩm định'));
    await tester.pumpAndSettle();
    expect(find.text('Đã lưu thẩm định.'), findsOneWidget);
    expect(repo.saves.single.$1, {'ve_sinh': 0, 'be_tong': 2, 'an_toan': 0});
    expect(repo.saves.single.$2, 'Che chắn tốt');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Đã chấm'), findsOneWidget);
  });

  testWidgets('chưa lưu mà thoát thì hỏi lại', (tester) async {
    final repo = FakeAppraisalRepository(total: 1);
    await _openList(tester, repo);
    await tester.tap(find.text('12 Lê Lợi, Hải Châu'));
    await tester.pumpAndSettle();

    await tester.tap(_star(4, 'An Toàn Lao Động'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Thoát khi chưa lưu?'), findsOneWidget);

    await tester.tap(find.text('Thoát'));
    await tester.pumpAndSettle();
    expect(find.text('2 công trình'), findsNothing);
    expect(find.text('Đã chấm'), findsNothing);
    expect(repo.saves, isEmpty);
  });
}
