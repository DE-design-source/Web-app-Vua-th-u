import 'dart:async';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_explore_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import 'home_harness.dart';

Future<List<Uri>> _open(
  WidgetTester tester,
  FakeContractorRepository repo, {
  bool settle = true,
  List<String>? pushed,
  Listenable? refresh,
  bool initialMap = false,
  VoidCallback? onChanged,
}) async {
  final opened = <Uri>[];
  await pumpHomePage(
    tester,
    ContractorExplorePage(
      repo: repo,
      location: const FakeLocationService(),
      tileUrl: '',
      refresh: refresh,
      onChanged: onChanged,
      initialMap: initialMap,
      open: (uri) async {
        opened.add(uri);
        return true;
      },
    ),
    pushed: pushed ?? [],
    settle: settle,
  );
  return opened;
}

void main() {
  testWidgets('hiện tin thi công: công ty, khoảng cách, dự án, ảnh, nút', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);

    expect(find.text('Khám phá'), findsOneWidget);
    expect(find.text('Hoạt động gần bạn'), findsOneWidget);
    expect(find.text('Tìm nhà thầu, dự án, khu vực…'), findsOneWidget);
    for (final label in ['Tất cả', 'Tổ đội', 'Thầu phụ']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Đang hoạt động gần bạn'), findsOneWidget);
    expect(find.text('Xem bản đồ'), findsOneWidget);
    expect(find.text('Hùng Phát'), findsOneWidget);
    expect(find.textContaining('Tổng thầu · '), findsOneWidget);
    expect(find.textContaining('2,4 km'), findsOneWidget);
    expect(
      find.text('Nhà phố Hải Châu: Đổ bê tông sàn tầng 2'),
      findsOneWidget,
    );
    expect(find.text('+2'), findsOneWidget);
    expect(find.text('Nhật ký có GPS'), findsOneWidget);
    expect(find.text('Xem hồ sơ'), findsOneWidget);
    expect(find.text('Liên hệ'), findsOneWidget);
  });

  testWidgets('Liên hệ chọn Gọi hoặc Zalo mở link ngoài', (tester) async {
    final repo = FakeContractorRepository();
    final opened = await _open(tester, repo);

    await tester.tap(find.text('Liên hệ'));
    await tester.pumpAndSettle();
    expect(find.text('Liên hệ Hùng Phát'), findsOneWidget);
    await tester.tap(find.text('Gọi điện'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Liên hệ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nhắn Zalo'));
    await tester.pumpAndSettle();

    expect(opened.map((u) => u.toString()), [
      'tel:0905000111',
      'https://zalo.me/0905000111',
    ]);
  });

  testWidgets('tin của mình có nhãn, không có Liên hệ', (tester) async {
    final repo = FakeContractorRepository()
      ..exploreData = [NtExploreItem.fromJson(ntExploreJson(mine: true))];
    await _open(tester, repo);

    expect(find.text('Của bạn'), findsOneWidget);
    expect(find.text('Liên hệ'), findsNothing);
  });

  testWidgets('đổi bộ lọc tải lại, rỗng thì báo không phù hợp', (tester) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);
    repo.exploreData = [];

    await tester.tap(find.text('Tổ đội'));
    await tester.pumpAndSettle();

    expect(repo.calls.last, 'explore to_doi');
    expect(find.text('Chưa có hoạt động thi công phù hợp'), findsOneWidget);
  });

  testWidgets('chưa có tin nào thì báo rỗng', (tester) async {
    final repo = FakeContractorRepository()..exploreData = [];
    await _open(tester, repo);

    expect(find.text('Chưa có hoạt động thi công'), findsOneWidget);
  });

  testWidgets('gõ tìm rồi tải theo từ khoá', (tester) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);

    await tester.enterText(find.byType(TextField), 'Hùng');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(repo.calls.last, 'explore all Hùng');
  });

  testWidgets('đang tải thì hiện vòng chờ', (tester) async {
    final gate = Completer<void>();
    final repo = FakeContractorRepository()..gate = gate.future;
    await _open(tester, repo, settle: false);
    expect(find.byType(AppLoading), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Hùng Phát'), findsOneWidget);
  });

  testWidgets('tải lỗi có nút thử lại', (tester) async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Mất mạng');
    await _open(tester, repo);
    expect(find.text('Mất mạng'), findsOneWidget);

    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Hùng Phát'), findsOneWidget);
  });

  testWidgets('đã có tin mà tải lại lỗi thì giữ tin, báo lỗi phía trên', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);
    repo.nextError = const ApiException('Mất mạng');

    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();

    expect(find.text('Mất mạng'), findsOneWidget);
    expect(find.text('Hùng Phát'), findsOneWidget);
  });

  testWidgets('đổi bộ lọc mà tải lỗi: không giữ tin của bộ lọc cũ', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);
    repo.nextError = const ApiException('Mất mạng');

    await tester.tap(find.text('Tổ đội'));
    await tester.pumpAndSettle();

    expect(find.text('Mất mạng'), findsOneWidget);
    expect(find.text('Hùng Phát'), findsNothing);
  });

  testWidgets('chưa có tin: vẫn kéo xuống để tải lại được', (tester) async {
    final repo = FakeContractorRepository()..exploreData = [];
    await _open(tester, repo);
    final before = repo.calls.where((c) => c.startsWith('explore')).length;

    // Khung test cao 2400: kéo đủ xa để vượt ngưỡng tải lại.
    await tester.timedDrag(
      find.text('Chưa có hoạt động thi công'),
      const Offset(0, 1200),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(
      repo.calls.where((c) => c.startsWith('explore')).length,
      greaterThan(before),
    );
  });

  testWidgets('mở dự án từ bản đồ rồi quay về: báo các tab khác tải lại', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    var changed = 0;
    await _open(tester, repo, initialMap: true, onChanged: () => changed++);
    await tester.tap(find.text('Nhà phố Hải Châu'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await popStub(tester);

    expect(changed, 1);
  });

  testWidgets('Bản đồ hiện dự án của tôi, bấm ghim mở chi tiết', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    final pushed = <String>[];
    await _open(tester, repo, pushed: pushed);
    await tester.tap(find.text('Xem bản đồ'));
    await tester.pumpAndSettle();

    expect(repo.calls, contains('projects'));
    expect(find.text('Hùng Phát'), findsNothing);
    expect(find.bySemanticsLabel('Mở dự án Nhà phố Hải Châu'), findsOneWidget);
    await tester.tap(find.text('Nhà phố Hải Châu'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(pushed, ['/nt/projects/5']);

    await popStub(tester);
    await tester.tap(find.text('Xem tin mới'));
    await tester.pumpAndSettle();
    expect(find.text('Hùng Phát'), findsOneWidget);
  });

  testWidgets('Bản đồ tải lỗi có nút thử lại', (tester) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);
    repo.nextError = const ApiException('Mất mạng');

    await tester.tap(find.text('Xem bản đồ'));
    await tester.pumpAndSettle();
    expect(find.text('Mất mạng'), findsOneWidget);

    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Mở dự án Nhà phố Hải Châu'), findsOneWidget);
  });

  testWidgets('được báo tải lại thì tải lại tin và bản đồ', (tester) async {
    final repo = FakeContractorRepository();
    final refresh = ValueNotifier<int>(0);
    addTearDown(refresh.dispose);
    await _open(tester, repo, refresh: refresh);
    await tester.tap(find.text('Xem bản đồ'));
    await tester.pumpAndSettle();
    repo.calls.clear();

    refresh.value++;
    await tester.pumpAndSettle();

    expect(repo.calls, unorderedEquals(['explore all', 'projects']));
  });

  testWidgets('chip < 10 km lọc gần tôi', (tester) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);

    await tester.dragUntilVisible(
      find.text('< 10 km'),
      find.byWidgetPredicate(
        (w) => w is ListView && w.scrollDirection == Axis.horizontal,
      ),
      const Offset(-200, 0),
    );
    await tester.ensureVisible(find.text('< 10 km'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('< 10 km'));
    await tester.pumpAndSettle();

    expect(repo.calls.last, 'explore near');
  });

  testWidgets('bấm Tìm trên bàn phím thì tải ngay theo từ khoá', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);

    await tester.enterText(find.byType(TextField), 'sơn');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(repo.calls.last, 'explore all sơn');
  });

  testWidgets('tin không có GPS thì không có nhãn GPS', (tester) async {
    final json = ntExploreJson()
      ..remove('lat')
      ..remove('lng');
    final repo = FakeContractorRepository()
      ..exploreData = [NtExploreItem.fromJson(json)];
    await _open(tester, repo);

    expect(find.text('Hùng Phát'), findsOneWidget);
    expect(find.text('Nhật ký có GPS'), findsNothing);
  });

  testWidgets('mở sẵn bản đồ, Xem tin mới quay về danh sách', (tester) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo, initialMap: true);

    expect(find.text('1 dự án có vị trí GPS'), findsOneWidget);
    expect(find.bySemanticsLabel('Mở dự án Nhà phố Hải Châu'), findsOneWidget);
    await tester.tap(find.text('Xem tin mới'));
    await tester.pumpAndSettle();

    expect(find.text('Hùng Phát'), findsOneWidget);
  });

  testWidgets('Xem hồ sơ mở báo cáo khách hàng trong app', (tester) async {
    final repo = FakeContractorRepository()
      ..portfolioData = const [
        NtPortfolioProject(name: 'Khác', report: '/bc/1-old'),
        NtPortfolioProject(name: 'Nhà phố Hải Châu', report: '/bc/70-abc'),
      ];
    await _open(tester, repo);

    await tester.tap(find.text('Xem hồ sơ'));
    await tester.pumpAndSettle();

    expect(find.text('Báo cáo thi công gửi quý khách hàng'), findsOneWidget);
    expect(find.text('CẬP NHẬT MỚI NHẤT'), findsOneWidget);
    expect(
      repo.calls,
      containsAllInOrder(['publicPortfolio /nt/9-abc', 'publicReport 70-abc']),
    );
  });

  testWidgets('chưa có vị trí thì đầu danh sách là Hoạt động mới nhất', (
    tester,
  ) async {
    await pumpHomePage(
      tester,
      ContractorExplorePage(
        repo: FakeContractorRepository(),
        location: const FakeLocationService(
          LocationResult.failed(LocationProblem.denied),
          false,
        ),
        tileUrl: '',
      ),
      pushed: [],
    );

    expect(find.text('Hoạt động mới nhất'), findsOneWidget);
    expect(find.text('Đang hoạt động gần bạn'), findsNothing);
  });
}
