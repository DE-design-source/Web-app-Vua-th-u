import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_report_pick_page.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import 'home_harness.dart';

void main() {
  late FakeContractorRepository repo;
  late List<String> pushed;

  setUp(() {
    repo = FakeContractorRepository()
      ..projectsData = [
        NtProject.fromJson(ntProjectJson()),
        NtProject.fromJson({
          ...ntProjectJson(id: 6, name: 'Biệt thự Sơn Trà'),
          'logs': 0,
        }),
      ];
    pushed = [];
  });

  Future<void> open(WidgetTester tester) => pumpHomePage(
    tester,
    ContractorReportPickPage(repo: repo, clock: homeNow),
    pushed: pushed,
  );

  testWidgets('chọn dự án mở báo cáo nhật ký mới nhất', (tester) async {
    await open(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Gửi báo cáo cho khách'), findsOneWidget);
    expect(
      find.text('Chọn dự án để gửi báo cáo nhật ký mới nhất.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Nhà phố Hải Châu'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('project 5'));
    expect(pushed, ['/nt/projects/5/logs/70/report']);
  });

  testWidgets('dự án chưa có nhật ký: nhắc chụp trước', (tester) async {
    await open(tester);
    await tester.tap(find.text('Biệt thự Sơn Trà'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dự án này chưa có nhật ký'), findsOneWidget);
    expect(pushed, isEmpty);
  });

  testWidgets('lọc Hoàn thành không có dự án', (tester) async {
    await open(tester);
    final done = find.widgetWithText(AppFilterChip, 'Hoàn thành');
    await tester.ensureVisible(done);
    await tester.pumpAndSettle();
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(find.text('Không có dự án ở mục này'), findsOneWidget);
    final running = find.widgetWithText(AppFilterChip, 'Đang thi công');
    await tester.ensureVisible(running);
    await tester.pumpAndSettle();
    await tester.tap(running);
    await tester.pumpAndSettle();
    expect(find.text('Nhà phố Hải Châu'), findsOneWidget);
  });

  testWidgets('chưa có dự án', (tester) async {
    repo.projectsData = [];
    await open(tester);
    expect(find.text('Chưa có dự án.'), findsOneWidget);
  });

  testWidgets('đã có danh sách mà kéo tải lại lỗi: báo lỗi, giữ danh sách', (
    tester,
  ) async {
    await open(tester);
    repo.nextError = const ApiException('Mất kết nối');
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    expect(find.text('Mất kết nối'), findsOneWidget);
    expect(find.text('Nhà phố Hải Châu'), findsOneWidget);
  });

  testWidgets('lỗi tải: bấm Thử lại thì tải lại', (tester) async {
    repo.nextError = const ApiException('Mất kết nối');
    await open(tester);
    expect(find.text('Mất kết nối'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Nhà phố Hải Châu'), findsOneWidget);
  });

  testWidgets('mở nhật ký mới nhất lỗi thì báo lỗi, không mở trang', (
    tester,
  ) async {
    await open(tester);
    repo.nextError = const ApiException('Mất kết nối');
    await tester.tap(find.text('Nhà phố Hải Châu'));
    await tester.pumpAndSettle();
    expect(find.text('Mất kết nối'), findsOneWidget);
    expect(pushed, isEmpty);
  });
}
