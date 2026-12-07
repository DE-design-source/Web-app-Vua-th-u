import 'dart:async';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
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
}) async {
  final opened = <Uri>[];
  await pumpHomePage(
    tester,
    ContractorExplorePage(
      repo: repo,
      location: const FakeLocationService(),
      tileUrl: '',
      refresh: refresh,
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
    for (final label in ['Tất cả', 'Gần tôi', 'Đã xác minh']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Hùng Phát'), findsOneWidget);
    expect(find.textContaining('Tổng thầu · '), findsOneWidget);
    expect(find.textContaining('2,4 km'), findsOneWidget);
    expect(find.text('Nhà phố Hải Châu'), findsOneWidget);
    expect(find.text('Đổ bê tông sàn tầng 2'), findsOneWidget);
    expect(find.text('+2'), findsOneWidget);
    expect(find.text('Xem hồ sơ'), findsOneWidget);
    expect(find.byTooltip('Gọi Hùng Phát'), findsOneWidget);
  });

  testWidgets('Xem hồ sơ, Gọi, Zalo mở link ngoài', (tester) async {
    final repo = FakeContractorRepository();
    final opened = await _open(tester, repo);

    await tester.tap(find.text('Xem hồ sơ'));
    await tester.tap(find.byTooltip('Gọi Hùng Phát'));
    await tester.tap(find.byTooltip('Nhắn Zalo Hùng Phát'));
    await tester.pump();

    expect(opened.map((u) => u.toString()), [
      'http://test/nt/9-abc',
      'tel:0905000111',
      'https://zalo.me/0905000111',
    ]);
  });

  testWidgets('tin của mình có nhãn, không có Gọi', (tester) async {
    final repo = FakeContractorRepository()
      ..exploreData = [NtExploreItem.fromJson(ntExploreJson(mine: true))];
    await _open(tester, repo);

    expect(find.text('Của bạn'), findsOneWidget);
    expect(find.byTooltip('Gọi Hùng Phát'), findsNothing);
  });

  testWidgets('đổi bộ lọc tải lại, rỗng thì báo không phù hợp', (tester) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);
    repo.exploreData = [];

    await tester.tap(find.text('Gần tôi'));
    await tester.pumpAndSettle();

    expect(repo.calls.last, 'explore near');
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

    await tester.tap(find.text('Gần tôi'));
    await tester.pumpAndSettle();

    expect(find.text('Mất mạng'), findsOneWidget);
    expect(find.text('Hùng Phát'), findsOneWidget);
  });

  testWidgets('Bản đồ hiện dự án của tôi, bấm ghim mở chi tiết', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    final pushed = <String>[];
    await _open(tester, repo, pushed: pushed);
    expect(find.text('Tin mới'), findsOneWidget);

    await tester.tap(find.text('Bản đồ'));
    await tester.pumpAndSettle();

    expect(repo.calls, contains('projects'));
    expect(find.text('Hùng Phát'), findsNothing);
    expect(find.bySemanticsLabel('Mở dự án Nhà phố Hải Châu'), findsOneWidget);
    await tester.tap(find.text('Nhà phố Hải Châu'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(pushed, ['/nt/projects/5']);

    await popStub(tester);
    await tester.tap(find.text('Tin mới'));
    await tester.pumpAndSettle();
    expect(find.text('Hùng Phát'), findsOneWidget);
  });

  testWidgets('Bản đồ tải lỗi có nút thử lại', (tester) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);
    repo.nextError = const ApiException('Mất mạng');

    await tester.tap(find.text('Bản đồ'));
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
    await tester.tap(find.text('Bản đồ'));
    await tester.pumpAndSettle();
    repo.calls.clear();

    refresh.value++;
    await tester.pumpAndSettle();

    expect(repo.calls, unorderedEquals(['explore all', 'projects']));
  });
}
