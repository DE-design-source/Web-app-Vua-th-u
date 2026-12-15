import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_site_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import 'project_page_harness.dart';

void main() {
  final site = NtSite.fromJson(ntSiteJson());
  late FakeContractorRepository repo;
  late List<Uri> opened;

  setUp(() {
    repo = FakeContractorRepository();
    opened = [];
  });

  Widget page(BuildContext context) => ContractorSitePage(
    repo: repo,
    site: site,
    openUrl: (uri) async {
      opened.add(uri);
      return true;
    },
  );

  testWidgets('hiện địa chỉ, ảnh và thông tin công trình', (tester) async {
    await openProjectPage(tester, page);
    expect(repo.calls, ['siteDetail 88']);
    expect(find.text('Chi tiết công trình'), findsOneWidget);
    expect(
      find.text('45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng'),
      findsNWidgets(2),
    );
    expect(find.text('Đà Nẵng · Xây phần thô · chụp 01/12/2026'), findsOne);
    expect(find.text('Thông tin công trình'), findsOneWidget);
    expect(find.text('Hùng Phát'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Xem 2 ảnh'), findsOneWidget);
    expect(find.text('Chụp nhật ký hôm nay'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('không có ảnh, không có toạ độ', (tester) async {
    repo.siteDetailData = NtSiteDetail.fromJson({
      ...ntSiteDetailJson(),
      'photos': <Object>[],
      'lat': null,
      'lng': null,
      'floors': null,
    });
    await openProjectPage(tester, page);
    expect(find.text('Chưa có ảnh.'), findsOneWidget);
    expect(find.text('Xem trên Google Maps'), findsNothing);
    expect(find.text('-'), findsOneWidget);
  });

  testWidgets('xem trên Google Maps mở đúng toạ độ', (tester) async {
    await openProjectPage(tester, page);
    await tester.ensureVisible(find.text('Xem trên Google Maps'));
    await tester.tap(find.text('Xem trên Google Maps'));
    await tester.pump();
    expect(opened.single.host, 'www.google.com');
    expect(opened.single.queryParameters['query'], '16.07,108.2');
  });

  testWidgets('không mở được Google Maps thì báo lỗi', (tester) async {
    await openProjectPage(
      tester,
      (_) => ContractorSitePage(
        repo: repo,
        site: site,
        openUrl: (_) async => false,
      ),
    );
    await tester.ensureVisible(find.text('Xem trên Google Maps'));
    await tester.tap(find.text('Xem trên Google Maps'));
    await tester.pumpAndSettle();
    expect(find.text('Không mở được Google Maps.'), findsOneWidget);
  });

  testWidgets('đã có chi tiết mà kéo tải lại lỗi: báo lỗi, giữ nội dung', (
    tester,
  ) async {
    await openProjectPage(tester, page);
    repo.nextError = const ApiException('Mất mạng.');
    final refresh = tester.widget<RefreshIndicator>(
      find.byType(RefreshIndicator),
    );
    await refresh.onRefresh();
    await tester.pumpAndSettle();
    expect(find.text('Mất mạng.'), findsOneWidget);
    expect(find.text('Thông tin công trình'), findsOneWidget);
  });

  testWidgets('tải lỗi hiện câu báo và thử lại được', (tester) async {
    repo.nextError = const ApiException('Không tìm thấy công trình.');
    await openProjectPage(tester, page);
    expect(find.text('Không tìm thấy công trình.'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Thông tin công trình'), findsOneWidget);
  });

  testWidgets('chụp nhật ký: mở máy ảnh cho công trình (chưa nhận), gửi xong '
      'thì đóng trang', (tester) async {
    final routes = <String>[];
    await openProjectPage(tester, page, routes: routes, result: true);
    await tester.tap(find.text('Chụp nhật ký hôm nay'));
    await tester.pumpAndSettle();
    // chỉ nhận công trình thành dự án khi gửi nhật ký (ở màn chụp), không nhận lúc mở máy ảnh
    expect(repo.calls, isNot(contains('claimSite 88')));
    expect(routes, ['/nt/sites/88/capture']);
    expect(find.byType(ContractorSitePage), findsNothing);
  });

  testWidgets('chưa chụp mà quay lại thì vẫn ở trang công trình', (
    tester,
  ) async {
    final routes = <String>[];
    await openProjectPage(tester, page, routes: routes);
    await tester.tap(find.text('Chụp nhật ký hôm nay'));
    await tester.pumpAndSettle();
    expect(routes, ['/nt/sites/88/capture']);
    expect(find.byType(ContractorSitePage), findsOneWidget);
    expect(repo.calls, isNot(contains('claimSite 88')));
  });
}
