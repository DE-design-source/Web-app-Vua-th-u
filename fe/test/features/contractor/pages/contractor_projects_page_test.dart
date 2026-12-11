import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_projects_page.dart';
import 'package:buildmap/features/contractor/widgets/project_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import 'project_page_harness.dart';

Future<FakeContractorRepository> _open(
  WidgetTester tester, {
  FakeContractorRepository? repo,
  List<String>? routes,
  Object? result,
  Listenable? refresh,
  VoidCallback? onChanged,
}) async {
  final r = repo ?? FakeContractorRepository();
  await openProjectPage(
    tester,
    (_) => ContractorProjectsPage(
      repo: r,
      tileUrl: '',
      refresh: refresh,
      onChanged: onChanged,
    ),
    routes: routes,
    result: result,
  );
  return r;
}

void main() {
  testWidgets(
    'hiện thẻ công ty, bộ lọc có số, thẻ dự án, công trình ghi nhận',
    (tester) async {
      await _open(tester);

      expect(find.text('Dự án'), findsWidgets);
      expect(find.text('Hồ sơ năng lực của bạn'), findsOneWidget);
      expect(find.text('Công Ty TNHH Xây Dựng Hùng Phát'), findsOneWidget);
      expect(find.text('HP'), findsOneWidget);
      expect(find.text('Tất cả'), findsOneWidget);
      expect(find.text('Đang thi công'), findsWidgets);
      expect(find.text('Hoàn thành'), findsOneWidget);
      expect(find.text('Nhà phố Hải Châu'), findsOneWidget);
      expect(find.text('Công trình Vua Thầu ghi nhận'), findsOneWidget);
      expect(find.text('Vua Thầu ghi nhận'), findsOneWidget);
      expect(find.text('Tạo dự án'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('lọc Hoàn thành khi chưa có dự án xong', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Hoàn thành'));
    await tester.pumpAndSettle();

    expect(find.text('Không có dự án hoàn thành'), findsOneWidget);
    expect(find.text('Công trình Vua Thầu ghi nhận'), findsNothing);
  });

  testWidgets('chưa có dự án: mời đăng tải, lưu xong thì tải lại', (
    tester,
  ) async {
    final routes = <String>[];
    final repo = FakeContractorRepository()
      ..homeData = NtHome.fromJson(ntHomeJson(projects: [], sites: []));
    await _open(tester, repo: repo, routes: routes, result: true);

    expect(find.text('Chưa có dự án'), findsOneWidget);
    await tester.tap(find.text('Đăng tải dự án'));
    await tester.pumpAndSettle();

    expect(routes, ['/nt/projects/new']);
    expect(repo.calls, ['home', 'home']);
  });

  testWidgets('nút Tạo dự án mở form tạo; đóng không lưu thì không tải lại', (
    tester,
  ) async {
    final routes = <String>[];
    var changed = 0;
    final repo = await _open(
      tester,
      routes: routes,
      onChanged: () => changed++,
    );

    await tester.tap(find.text('Tạo dự án'));
    await tester.pumpAndSettle();

    expect(routes, ['/nt/projects/new']);
    expect(repo.calls, ['home']);
    expect(changed, 0);
  });

  testWidgets('có khung: tạo, mở chi tiết, nhận công trình đều báo khung', (
    tester,
  ) async {
    var changed = 0;
    final repo = await _open(tester, result: true, onChanged: () => changed++);

    await tester.tap(find.text('Tạo dự án'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nhà phố Hải Châu'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byTooltip(
        'Chụp nhật ký 45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng',
      ),
    );
    await tester.pumpAndSettle();

    expect(changed, 3);
    expect(repo.calls.where((c) => c == 'home'), hasLength(1));
  });

  testWidgets('khung báo tải lại: gọi lại máy chủ, giữ bộ lọc đang chọn', (
    tester,
  ) async {
    final refresh = ValueNotifier(0);
    addTearDown(refresh.dispose);
    final repo = await _open(tester, refresh: refresh);
    await tester.tap(find.text('Hoàn thành'));
    await tester.pumpAndSettle();

    repo.homeData = NtHome.fromJson(
      ntHomeJson(
        projects: [
          ntProjectJson(),
          ntProjectJson(id: 6, name: 'Biệt thự Sơn Trà', status: 'hoan_thanh'),
        ],
      ),
    );
    refresh.value++;
    await tester.pumpAndSettle();

    expect(repo.calls, ['home', 'home']);
    expect(find.text('Biệt thự Sơn Trà'), findsOneWidget);
    expect(find.text('Nhà phố Hải Châu'), findsNothing);
  });

  testWidgets('bấm thẻ dự án mở chi tiết rồi tải lại', (tester) async {
    final routes = <String>[];
    final repo = await _open(tester, routes: routes);

    await tester.tap(find.text('Nhà phố Hải Châu'));
    await tester.pumpAndSettle();

    expect(routes, ['/nt/projects/5']);
    expect(repo.calls, ['home', 'home']);
  });

  testWidgets('mở chi tiết công trình ghi nhận, đóng thì tải lại', (
    tester,
  ) async {
    final routes = <String>[];
    final repo = await _open(tester, routes: routes);

    await tester.ensureVisible(
      find.text('45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng'),
    );
    await tester.tap(
      find.text('45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng'),
    );
    await tester.pumpAndSettle();

    expect(routes, ['/nt/sites/88']);
    expect(repo.calls, ['home', 'home']);
  });

  testWidgets('chụp nhật ký công trình ghi nhận: mở camera, chưa nhận về', (
    tester,
  ) async {
    final routes = <String>[];
    final repo = await _open(tester, routes: routes);

    await tester.tap(
      find.byTooltip(
        'Chụp nhật ký 45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng',
      ),
    );
    await tester.pumpAndSettle();

    expect(repo.calls, isNot(contains('claimSite 88')));
    expect(routes, ['/nt/sites/88/capture']);
  });

  testWidgets('chia sẻ hồ sơ năng lực: chép link, mở Zalo', (tester) async {
    final platform = mockProjectPlatform(tester);
    await _open(tester);

    await tester.tap(find.byTooltip('Chia sẻ hồ sơ năng lực'));
    await tester.pumpAndSettle();

    expect(platform.copied.single, contains('http://test/nt/9-abc'));
    expect(platform.launched, ['https://zalo.me/']);
    expect(
      find.text(
        'Đã chép link hồ sơ năng lực. Dán vào Zalo / Messenger gửi khách.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('thẻ công ty: xác minh, số liệu, nút Chia sẻ mở chia sẻ', (
    tester,
  ) async {
    final platform = mockProjectPlatform(tester);
    await _open(tester);

    expect(find.byIcon(ProjectIcons.verified), findsOneWidget);
    expect(find.text('Nhà thầu xây dựng · Đà Nẵng'), findsOneWidget);
    expect(find.text('Nhật ký'), findsOneWidget);
    await tester.tap(find.text('Chia sẻ'));
    await tester.pumpAndSettle();

    expect(platform.launched, ['https://zalo.me/']);
  });

  testWidgets('thẻ dự án: số ảnh trên ảnh, khu vực và số ngày', (tester) async {
    await _open(tester);

    expect(find.text('18 ảnh'), findsOneWidget);
    expect(find.textContaining('Phường Hải Châu · '), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('chia sẻ lỗi hiện câu báo', (tester) async {
    final repo = await _open(tester);
    repo.nextError = const ApiException('Hết phiên');

    await tester.tap(find.byTooltip('Chia sẻ hồ sơ năng lực'));
    await tester.pumpAndSettle();

    expect(find.text('Hết phiên'), findsOneWidget);
  });

  testWidgets('xem bản đồ dự án, bấm ghim mở chi tiết', (tester) async {
    final routes = <String>[];
    await _open(tester, routes: routes);

    await tester.tap(find.byTooltip('Xem bản đồ dự án'));
    await tester.pumpAndSettle();

    expect(find.text('Tạo dự án'), findsNothing);
    expect(find.byTooltip('Xem danh sách dự án'), findsOneWidget);
    expect(find.bySemanticsLabel('Mở dự án Nhà phố Hải Châu'), findsOneWidget);
    await tester.tap(find.text('Nhà phố Hải Châu'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(routes, ['/nt/projects/5']);
  });

  testWidgets('bản đồ chưa có dự án có toạ độ thì nhắc chụp nhật ký', (
    tester,
  ) async {
    final repo = FakeContractorRepository()
      ..homeData = NtHome.fromJson(ntHomeJson(projects: []));
    await _open(tester, repo: repo);

    await tester.tap(find.byTooltip('Xem bản đồ dự án'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining(
        'Dự án hiện trên bản đồ sau lần chụp nhật ký đầu tiên',
      ),
      findsOneWidget,
    );
  });

  testWidgets('lỗi tải: hiện câu báo và thử lại', (tester) async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Mất mạng');
    await _open(tester, repo: repo);

    expect(find.text('Chưa tải được'), findsOneWidget);
    expect(find.text('Mất mạng'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();

    expect(find.text('Nhà phố Hải Châu'), findsOneWidget);
  });
}
