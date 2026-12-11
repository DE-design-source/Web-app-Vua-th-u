import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/site/pages/public_site_list_page.dart';
import 'package:buildmap/features/site/public_site_list_controller.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_site_repository.dart';

typedef _Opened = ({List<int> opened, List<String> events});

Future<_Opened> _open(WidgetTester tester, {int failures = 0}) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeSiteRepository(
    const SiteMapModel(mine: [], others: [], dupDays: 30),
    failures: failures,
  );
  final opened = <int>[];
  final events = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: PublicSiteListPage(
        controller: PublicSiteListController(repo),
        onOpen: opened.add,
        onAccount: () => events.add('account'),
        now: () => DateTime.utc(2026, 12, 9, 5),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (opened: opened, events: events);
}

void main() {
  testWidgets('Trang chủ khách: số công trình, mới chụp trước, mở chi tiết', (
    tester,
  ) async {
    final (:opened, :events) = await _open(tester);
    expect(find.text('2 công trình, mới chụp trước'), findsOneWidget);
    expect(find.text('44E Võ Thị Sáu'), findsOneWidget);
    expect(find.text('P. Tân Định, TP. Hồ Chí Minh'), findsOneWidget);
    expect(find.text('Thiết Thạch'), findsOneWidget);
    expect(find.text('Xây phần thô'), findsOneWidget);
    expect(find.text('Hôm qua'), findsOneWidget);
    expect(find.text('Hải Châu'), findsOneWidget);
    expect(find.text('3 tháng trước'), findsOneWidget);

    await tester.tap(find.text('44E Võ Thị Sáu'));
    expect(opened, [41]);

    await tester.tap(find.byTooltip('Tài khoản và cài đặt'));
    expect(events, ['account']);
  });

  testWidgets('lỗi mạng: báo lỗi, thử lại thì có danh sách', (tester) async {
    await _open(tester, failures: 1);
    expect(find.text('Mất mạng'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('2 công trình, mới chụp trước'), findsOneWidget);
  });
}
