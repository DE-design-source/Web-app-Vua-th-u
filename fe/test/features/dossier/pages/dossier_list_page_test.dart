import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/dossier/dossier_list_controller.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:buildmap/features/dossier/pages/dossier_list_page.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_dossier_repository.dart';

/// Bản giả trả về tóm tắt và danh sách tùy chỉnh.
class _Repo extends FakeDossierRepository {
  _Repo({Map<String, Object?>? summaryData, List<Map<String, Object?>>? items})
    : summaryData = summaryData ?? _summary(),
      items = items ?? [dossierJson()];

  Map<String, Object?> summaryData;
  List<Map<String, Object?>> items;

  @override
  Future<DossierHomeModel> home(String tab, {int offset = 0}) async {
    await super.home(tab, offset: offset);
    return DossierHomeModel.fromJson({...summaryData, 'rows': items});
  }
}

Map<String, Object?> _summary({
  int todo = 1,
  int approved = 2,
  List<Map<String, Object?>>? tabs,
}) => {
  'tabs':
      tabs ??
      [
        {'key': '', 'label': 'Tất cả', 'count': 1},
        {'key': 'can_lam', 'label': 'Cần xử lý', 'count': 1},
      ],
  'total': 1,
  'todo': todo,
  'money': {...moneyJson, 'approved': approved},
};

Future<DossierListController> _open(
  WidgetTester tester,
  _Repo repo, {
  VoidCallback? onCapture,
}) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = DossierListController(repo);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: (s) =>
          MaterialPageRoute<void>(builder: (_) => Text(s.name ?? '')),
      home: DossierListPage(
        controller: controller,
        repository: repo,
        config: AppConfigModel.fromJson(configJson),
        userName: 'Nguyễn Văn A',
        onChanged: () {},
        onCapture: onCapture,
      ),
    ),
  );
  unawaited(controller.load());
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  testWidgets('lỗi tải danh sách: hiện lỗi, bấm Thử lại tải lại', (
    tester,
  ) async {
    final repo = _Repo()..nextError = const ApiException('Mất kết nối');
    await _open(tester, repo);
    expect(find.text('Mất kết nối'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(repo.calls.where((c) => c == 'home '), hasLength(2));
    expect(find.text('12 Lê Lợi, Đà Nẵng'), findsOneWidget);
  });

  testWidgets('rỗng: chưa có hồ sơ, rồi mục lọc không có hồ sơ', (
    tester,
  ) async {
    final repo = _Repo(items: []);
    var captures = 0;
    final controller = await _open(tester, repo, onCapture: () => captures++);
    expect(find.text('Nộp hồ sơ đầu tiên'), findsOneWidget);
    expect(
      find.text('Chụp công trình đang xây (ít nhất 5 ảnh) rồi tải lên.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Chụp ảnh công trình'));
    expect(captures, 1);
    unawaited(controller.selectTab('todo'));
    await tester.pumpAndSettle();
    expect(find.text('Không có hồ sơ ở mục này'), findsOneWidget);
  });

  testWidgets('chip có số 0 bị ẩn, Tất cả luôn hiện', (tester) async {
    final repo = _Repo(
      summaryData: _summary(
        tabs: [
          {'key': '', 'label': 'Tất cả', 'count': 1},
          {'key': 'tu_choi', 'label': 'Từ chối', 'count': 0},
          {'key': 'can_lam', 'label': 'Cần xử lý', 'count': 1},
        ],
      ),
    );
    await _open(tester, repo);
    expect(find.widgetWithText(AppFilterChip, 'Tất cả'), findsOneWidget);
    expect(find.widgetWithText(AppFilterChip, 'Cần xử lý'), findsOneWidget);
    expect(find.text('Từ chối'), findsNothing);
  });

  testWidgets('Đang duyệt, Đã duyệt luôn hiện; thẻ tiền mở Lịch sử', (
    tester,
  ) async {
    final repo = _Repo(
      summaryData: _summary(
        tabs: [
          {'key': '', 'label': 'Tất cả', 'count': 1},
          {'key': 'dang_duyet', 'label': 'Đang duyệt', 'count': 0},
          {'key': 'da_duyet', 'label': 'Đã duyệt', 'count': 0},
        ],
      ),
    );
    await _open(tester, repo);
    expect(find.widgetWithText(AppFilterChip, 'Đang duyệt'), findsOneWidget);
    expect(find.widgetWithText(AppFilterChip, 'Đã duyệt'), findsOneWidget);
    expect(find.text('ĐÃ NHẬN'), findsOneWidget);
    expect(find.byTooltip('Ví'), findsOneWidget);
    await tester.tap(find.text('Lịch sử →'));
    await tester.pumpAndSettle();
    expect(find.text(AppRoutes.income), findsOneWidget);
  });

  testWidgets('đủ hồ sơ đã duyệt, không có việc cần làm', (tester) async {
    await _open(tester, _Repo(summaryData: _summary(todo: 0, approved: 5)));
    expect(
      find.text('Đủ 5 hồ sơ đã duyệt, kế toán sẽ chuyển khoản sớm.'),
      findsOneWidget,
    );
    expect(find.textContaining('cần bạn xử lý'), findsNothing);
  });

  testWidgets('thẻ hồ sơ: ảnh lỗi chỉ khi còn sửa được, giai đoạn, tiền', (
    tester,
  ) async {
    final sent = {
      ...dossierJson(id: 1, status: 'cho_duyet', address: 'Đã gửi'),
      'stage': 'Thi công móng',
      'amount': 42000,
    };
    await _open(tester, _Repo(items: [sent, dossierJson(id: 2)]));
    expect(find.text('Đã gửi'), findsOneWidget);
    expect(find.textContaining('Thi công móng'), findsOneWidget);
    expect(find.text(formatMoney(42000)), findsOneWidget);
    expect(find.text('1 ảnh lỗi'), findsOneWidget);
    // Tiền căn phải, cùng dòng với giai đoạn (ui-rules mục 5).
    final money = tester.getRect(find.text(formatMoney(42000)));
    final stage = tester.getRect(find.textContaining('Thi công móng'));
    expect(money.left, greaterThan(stage.right));
    expect(money.center.dy, moreOrLessEquals(stage.center.dy, epsilon: 4));
  });

  testWidgets('còn hồ sơ trên máy chủ: bấm Tải thêm hồ sơ để tải trang sau', (
    tester,
  ) async {
    final repo = _Repo(summaryData: {..._summary(), 'has_more': true});
    await _open(tester, repo);
    expect(find.text('Tải thêm hồ sơ'), findsOneWidget);

    repo
      ..summaryData = _summary()
      ..items = [dossierJson(id: 99, address: 'Hồ sơ trang sau')];
    await tester.ensureVisible(find.text('Tải thêm hồ sơ'));
    await tester.tap(find.text('Tải thêm hồ sơ'));
    await tester.pumpAndSettle();

    expect(repo.calls, contains('home  +1'));
    expect(find.text('Hồ sơ trang sau'), findsOneWidget);
    expect(find.text('Tải thêm hồ sơ'), findsNothing);
  });
}
