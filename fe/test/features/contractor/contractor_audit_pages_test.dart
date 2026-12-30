import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/pages/contractor_explore_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_home_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_pin_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_projects_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import 'fake_contractor_repository.dart';
import 'contractor_json.dart';

import 'package:buildmap/features/contractor/contractor_home_model.dart';

import 'pages/home_harness.dart';

void _resume(WidgetTester tester) {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
}

void main() {
  late FakeContractorRepository repo;
  setUp(() => repo = FakeContractorRepository());

  group('Trang chủ để nền qua đêm', () {
    late DateTime now;

    Future<void> open(WidgetTester tester) {
      // 20:00 thứ Sáu 04/12 giờ Việt Nam; nhật ký gần nhất chụp cùng ngày.
      now = DateTime.utc(2026, 12, 4, 13);
      return pumpHomePage(
        tester,
        ContractorHomePage(
          repo: repo,
          onCapture: () {},
          onOpenProjects: () {},
          clock: () => now,
        ),
        pushed: [],
      );
    }

    testWidgets('sáng mở lại: đổi ngày, lời chào, nhãn cập nhật và tải lại', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Chào buổi tối!'), findsOneWidget);
      expect(find.textContaining('Cập nhật hôm nay'), findsOneWidget);
      now = DateTime.utc(2026, 12, 5, 1);
      _resume(tester);
      await tester.pumpAndSettle();
      expect(find.text('Chào buổi sáng!'), findsOneWidget);
      expect(find.textContaining('Thứ bảy, 5 tháng 12'), findsOneWidget);
      expect(find.textContaining('Cập nhật hôm qua'), findsOneWidget);
      expect(repo.calls.where((c) => c == 'home').length, 2);
    });

    testWidgets('kéo tải lại cũng lấy giờ mới', (tester) async {
      await open(tester);
      now = DateTime.utc(2026, 12, 5, 1);
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 1200),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Chào buổi sáng!'), findsOneWidget);
      expect(find.textContaining('Cập nhật hôm qua'), findsOneWidget);
    });
  });

  testWidgets('tiêu đề Khám phá / Bản đồ theo nội dung đang xem', (
    tester,
  ) async {
    await pumpHomePage(
      tester,
      ContractorExplorePage(
        repo: repo,
        location: const FakeLocationService(),
        tileUrl: '',
        initialMap: true,
      ),
      pushed: [],
    );
    expect(find.text('Bản đồ'), findsOneWidget);
    await tester.tap(find.text('Xem tin mới'));
    await tester.pumpAndSettle();
    expect(find.text('Khám phá'), findsOneWidget);
    expect(find.text('Dự án của bạn trên bản đồ'), findsNothing);
  });

  group('mọi tab tải lại', () {
    testWidgets('đóng trang công trình ở Trang chủ, thêm tên', (tester) async {
      var changed = 0;
      repo.homeData = NtHome.fromJson({
        ...ntHomeJson(),
        'user': {
          ...(ntHomeJson()['user'] as Map<String, Object?>),
          'name': '0905000111',
        },
        'profile': {...ntProfileJson(company: ''), 'brand': ''},
      });
      await pumpHomePage(
        tester,
        ContractorHomePage(
          repo: repo,
          onCapture: () {},
          onOpenProjects: () {},
          onChanged: () => changed++,
          clock: homeNow,
        ),
        pushed: [],
      );
      await tester.tap(find.textContaining('45 Nguyễn Văn Linh').first);
      await tester.pumpAndSettle();
      await popStub(tester);
      expect(changed, 1);
      await tester.tap(find.text('Thêm tên'));
      await tester.pumpAndSettle();
      await popStub(tester);
      expect(changed, 2);
    });

    testWidgets('đóng trang công trình ở tab Dự án', (tester) async {
      var changed = 0;
      await pumpHomePage(
        tester,
        ContractorProjectsPage(
          repo: repo,
          tileUrl: '',
          onChanged: () => changed++,
        ),
        pushed: [],
      );
      await tester.tap(find.textContaining('45 Nguyễn Văn Linh').first);
      await tester.pumpAndSettle();
      await popStub(tester);
      expect(changed, 1);
    });
  });

  testWidgets('ghim: mất mạng lúc tìm địa chỉ thì báo lỗi mạng', (
    tester,
  ) async {
    await pumpHomePage(
      tester,
      ContractorPinPage(
        repo: repo,
        location: const FakeLocationService(),
        tileUrl: '',
      ),
      pushed: [],
      height: 780,
    );
    repo.nextError = const ApiException('Không có mạng.');
    await tester.enterText(find.byType(TextField), '12 Lê Lợi');
    await tester.tap(find.byTooltip('Tìm'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Không có mạng.'), findsOneWidget);
    expect(find.textContaining('Không tìm thấy địa chỉ này'), findsNothing);
  });
}
