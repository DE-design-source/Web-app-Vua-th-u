import 'dart:async';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_home_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import 'home_harness.dart';

void main() {
  late FakeContractorRepository repo;
  late List<String> pushed;
  late int captures;
  late int openProjects;

  setUp(() {
    repo = FakeContractorRepository();
    pushed = [];
    captures = 0;
    openProjects = 0;
  });

  Future<void> open(
    WidgetTester tester, {
    Listenable? refresh,
    VoidCallback? onChanged,
    Object? Function(String name)? result,
  }) => pumpHomePage(
    tester,
    ContractorHomePage(
      repo: repo,
      onCapture: () => captures++,
      onOpenProjects: () => openProjects++,
      refresh: refresh,
      onChanged: onChanged,
      clock: homeNow,
    ),
    pushed: pushed,
    result: result,
  );

  int homeCalls() => repo.calls.where((c) => c == 'home').length;

  testWidgets('hiện đủ trang chủ ở bề rộng 360, chữ 1.3 không tràn', (
    tester,
  ) async {
    await open(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Chào buổi sáng!'), findsOneWidget);
    expect(find.text('Thứ Bảy, 5 tháng 12'), findsOneWidget);
    expect(find.text('Hôm nay bạn đang thi công ở đâu?'), findsOneWidget);
    expect(find.text('Chụp nhật ký hôm nay'), findsOneWidget);
    expect(find.text('Tự động lưu ngày giờ & GPS'), findsOneWidget);
    expect(find.text('Công ty TNHH Xây dựng Hùng Phát'), findsOneWidget);
    expect(find.text('Vua Thầu Map'), findsOneWidget);
    expect(find.text('HP'), findsOneWidget);
    expect(find.text('Đã xác minh'), findsOneWidget);
    expect(find.text('Đà Nẵng'), findsOneWidget);
    expect(find.text('4.8 · 3 đánh giá'), findsOneWidget);
    expect(find.text('12 năm KN'), findsOneWidget);
    expect(find.text('Biệt thự'), findsOneWidget);
    expect(find.text('Lượt xem'), findsOneWidget);
    expect(find.text('Công trình của bạn'), findsOneWidget);
    expect(find.text('Nhà phố Hải Châu'), findsOneWidget);
    expect(find.text('Đang thi công · Ngày 16'), findsOneWidget);
    expect(find.text('Cập nhật hôm qua'), findsOneWidget);
    expect(find.text('Dự án'), findsOneWidget);
    expect(find.text('Nhật ký'), findsNothing);
    expect(find.byTooltip('Tài khoản & cài đặt'), findsNothing);
    expect(find.text('Công trình Vua Thầu ghi nhận'), findsOneWidget);
    expect(
      find.text('45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng'),
      findsOneWidget,
    );
    expect(
      find.text('Xây phần thô · Đà Nẵng · chụp 01/12 · 6 ảnh'),
      findsOneWidget,
    );
    expect(find.text('Nhận'), findsOneWidget);
  });

  testWidgets('bấm Chụp nhật ký hôm nay và Xem tất cả', (tester) async {
    await open(tester);
    await tester.tap(find.text('Chụp nhật ký hôm nay'));
    await tester.tap(find.text('Xem tất cả'));
    expect(captures, 1);
    expect(openProjects, 1);
  });

  testWidgets('mở dự án, quay về thì tải lại', (tester) async {
    await open(tester);
    await tester.tap(find.text('Nhà phố Hải Châu'));
    await tester.pumpAndSettle();
    expect(pushed, ['/nt/projects/5']);
    await popStub(tester);
    expect(homeCalls(), 2);
  });

  testWidgets('Đăng dự án: chỉ tải lại khi đã lưu', (tester) async {
    await open(tester, result: (name) => name == '/nt/projects/new');
    await tester.tap(find.text('Đăng dự án'));
    await tester.pumpAndSettle();
    expect(pushed, ['/nt/projects/new']);
    await popStub(tester);
    expect(homeCalls(), 2);
  });

  testWidgets('Đăng dự án rồi đóng: không tải lại', (tester) async {
    await open(tester);
    await tester.tap(find.text('Đăng dự án'));
    await tester.pumpAndSettle();
    await popStub(tester);
    expect(homeCalls(), 1);
  });

  testWidgets('mở chi tiết công trình ghi nhận, đóng thì tải lại', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(
      find.text('45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng'),
    );
    await tester.pumpAndSettle();
    expect(pushed, ['/nt/sites/88']);
    await popStub(tester);
    expect(homeCalls(), 2);
  });

  testWidgets('Nhận công trình: mở chụp nhật ký cho dự án', (tester) async {
    await open(tester);
    await tester.tap(find.text('Nhận'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('claimSite 88'));
    expect(pushed, ['/nt/projects/5/capture']);
    await popStub(tester);
    expect(homeCalls(), 2);
  });

  testWidgets('Nhận công trình lỗi: báo lỗi, không mở camera', (tester) async {
    await open(tester);
    repo.nextError = const ApiException('Công trình đã có nhà thầu khác.');
    await tester.tap(find.text('Nhận'));
    await tester.pumpAndSettle();
    expect(find.text('Công trình đã có nhà thầu khác.'), findsOneWidget);
    expect(pushed, isEmpty);
  });

  testWidgets('có nút Tài khoản & cài đặt khi khung truyền vào', (
    tester,
  ) async {
    var accounts = 0;
    await pumpHomePage(
      tester,
      ContractorHomePage(
        repo: repo,
        onCapture: () {},
        onOpenProjects: () {},
        onOpenAccount: () => accounts++,
        clock: homeNow,
      ),
      pushed: pushed,
    );
    await tester.tap(find.byTooltip('Tài khoản & cài đặt'));
    expect(accounts, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Báo cáo KH mở trang chọn dự án', (tester) async {
    await open(tester);
    await tester.tap(find.text('Báo cáo KH'));
    await tester.pumpAndSettle();
    expect(find.text('Gửi báo cáo cho khách'), findsOneWidget);
    expect(repo.calls, contains('projects'));
  });

  testWidgets('đang tải: hiện vòng chờ, chưa có thẻ công ty', (tester) async {
    final gate = Completer<void>();
    repo.gate = gate.future;
    await pumpHomePage(
      tester,
      ContractorHomePage(
        repo: repo,
        onCapture: () {},
        onOpenProjects: () {},
        clock: homeNow,
      ),
      pushed: pushed,
      settle: false,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Đăng dự án'), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Đăng dự án'), findsOneWidget);
  });

  testWidgets('lỗi tải lần đầu: hiện Thử lại, bấm thì tải lại', (tester) async {
    repo.nextError = const ApiException('Mất kết nối');
    await open(tester);
    expect(find.text('Chưa tải được'), findsOneWidget);
    expect(find.text('Mất kết nối'), findsOneWidget);
    expect(find.text('Đăng dự án'), findsNothing);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Nhà phố Hải Châu'), findsOneWidget);
  });

  testWidgets('chưa có dự án và công trình: hướng dẫn đăng dự án', (
    tester,
  ) async {
    repo.homeData = NtHome.fromJson(ntHomeJson(projects: [], sites: []));
    await open(tester);
    expect(
      find.text(
        'Chưa có dự án. Bấm "Đăng dự án" để tạo, rồi chụp nhật ký hằng ngày.',
      ),
      findsOneWidget,
    );
    expect(find.text('Xem tất cả'), findsNothing);
    expect(find.text('Công trình Vua Thầu ghi nhận'), findsNothing);
  });

  testWidgets('kéo xuống và báo tải lại đều gọi lại máy chủ', (tester) async {
    final refresh = ValueNotifier(0);
    addTearDown(refresh.dispose);
    await open(tester, refresh: refresh);
    await tester.fling(
      find.text('Chụp nhật ký hôm nay'),
      const Offset(0, 1200),
      1000,
    );
    await tester.pumpAndSettle();
    expect(homeCalls(), 2);
    refresh.value++;
    await tester.pumpAndSettle();
    expect(homeCalls(), 3);
  });
  testWidgets('có khung: mở dự án, đăng dự án, nhận công trình đều báo khung', (
    tester,
  ) async {
    var changed = 0;
    await open(
      tester,
      onChanged: () => changed++,
      result: (name) => name == '/nt/projects/new',
    );
    await tester.tap(find.text('Nhà phố Hải Châu'));
    await tester.pumpAndSettle();
    await popStub(tester);
    await tester.tap(find.text('Đăng dự án'));
    await tester.pumpAndSettle();
    await popStub(tester);
    await tester.tap(find.text('Nhận'));
    await tester.pumpAndSettle();
    await popStub(tester);
    expect(changed, 3);
    expect(homeCalls(), 1);
  });

  testWidgets('có khung: đóng Đăng dự án khi chưa lưu thì không báo', (
    tester,
  ) async {
    var changed = 0;
    await open(tester, onChanged: () => changed++);
    await tester.tap(find.text('Đăng dự án'));
    await tester.pumpAndSettle();
    await popStub(tester);
    expect(changed, 0);
  });

  testWidgets('hồ sơ công ty trống: nhắc cập nhật ở Cài đặt', (tester) async {
    repo.homeData = NtHome.fromJson({
      ...ntHomeJson(),
      'profile': {
        ...ntProfileJson(),
        'specialties': <String>[],
        'regions': '',
        'years': 0,
        'verified': false,
        'reviews': 0,
      },
    });
    await open(tester);
    expect(
      find.text('Cập nhật hồ sơ công ty ở Cài đặt (nút hồ sơ góc trên).'),
      findsOneWidget,
    );
    expect(find.text('Đã xác minh'), findsNothing);
  });
}
