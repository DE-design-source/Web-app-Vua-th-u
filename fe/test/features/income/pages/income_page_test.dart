import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/income/income_controller.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/features/income/pages/income_page.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_income_repository.dart';

Future<List<String>> _open(
  WidgetTester tester,
  FakeIncomeRepository repository, {
  Size size = const Size(390, 1400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final pushed = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: IncomePage(
        controller: IncomeController<IncomeModel>(repository.income),
        config: AppConfigModel.fromJson(configJson),
      ),
      onGenerateRoute: (settings) {
        pushed.add(settings.name ?? '');
        return MaterialPageRoute<void>(builder: (_) => const SizedBox());
      },
    ),
  );
  await tester.pumpAndSettle();
  return pushed;
}

void main() {
  testWidgets('chưa nhận lần nào, chưa có tài khoản nhận tiền', (tester) async {
    final repository = FakeIncomeRepository(incomeJson());
    final pushed = await _open(tester, repository);

    expect(find.text('Thu nhập'), findsOneWidget);
    expect(find.text('Tiền nghiệm thu của bạn'), findsOneWidget);
    expect(
      find.text('Cần thêm 3 hồ sơ được duyệt để nhận 175.000đ trở lên.'),
      findsOneWidget,
    );
    expect(find.text('Chưa có tài khoản nhận tiền'), findsOneWidget);
    expect(find.text('Lịch sử nhận tiền'), findsOneWidget);
    expect(find.text('Chưa nhận lần nào'), findsOneWidget);

    await tester.tap(find.text('Thêm'));
    await tester.pumpAndSettle();
    expect(pushed, ['/account/bank']);
    expect(repository.loads, 1);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(repository.loads, 2);
  });

  testWidgets('chưa có tiền chờ trả thì không ghi số tiền 0đ', (tester) async {
    final json = incomeJson();
    json['money'] = {...moneyJson, 'paid': 0, 'owed': 0, 'approved': 0};
    await _open(tester, FakeIncomeRepository(json));

    expect(
      find.text('Cần thêm 5 hồ sơ được duyệt nữa là kế toán chuyển khoản.'),
      findsOneWidget,
    );
    expect(find.textContaining('0đ trở lên'), findsNothing);
  });

  testWidgets('lỗi lần đầu thì thử lại được', (tester) async {
    final repository = FakeIncomeRepository(incomeJson())..failures = 1;
    await _open(tester, repository);

    expect(find.text('Chưa tải được'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa tải được'), findsNothing);
    expect(find.text('Lịch sử nhận tiền'), findsOneWidget);
  });

  testWidgets('tải lại lỗi thì giữ dữ liệu và báo lỗi', (tester) async {
    final repository = FakeIncomeRepository(incomeJson());
    await _open(tester, repository);

    repository.failures = 1;
    await tester.fling(
      find.byType(ListView),
      const Offset(0, AppSize.thumb * 4),
      1000,
    );
    await tester.pumpAndSettle();
    expect(repository.loads, 2);
    expect(
      find.text('Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại.'),
      findsOneWidget,
    );
    expect(find.text('Lịch sử nhận tiền'), findsOneWidget);
  });

  testWidgets('có phiếu chi và tài khoản nhận tiền', (tester) async {
    final repository = FakeIncomeRepository(
      incomeJson(
        bank: {'name': 'Vietcombank', 'no': '0123456789', 'owner': 'NGUYEN A'},
        payouts: [payoutJson()],
      ),
    );
    final pushed = await _open(tester, repository);

    expect(find.text('Chưa nhận lần nào'), findsNothing);
    expect(find.text('Ngân hàng'), findsOneWidget);
    expect(find.text('****6789'), findsOneWidget);
    expect(find.text('+210.000đ'), findsOneWidget);
    expect(find.text('1 lần'), findsOneWidget);
    // Tiền nằm ở cột phải của dòng (ui-rules mục 5), không làm tiêu đề.
    final tile = tester.widget<AppListTile>(find.byType(AppListTile).last);
    expect(tile.title, '01/12/2026');
    expect(tile.subtitle, 'PC-00003 · 6 hồ sơ · GD FT1');
    expect((tile.trailing as AppText?)?.text, '+210.000đ');
    expect((tile.trailing as AppText?)?.tone, AppTone.success);

    await tester.tap(find.text('Sửa'));
    await tester.pumpAndSettle();
    expect(find.text('Đổi tài khoản nhận tiền'), findsOneWidget);
    await tester.tap(find.text('Đã hiểu'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('+210.000đ'));
    await tester.pumpAndSettle();
    expect(pushed, ['/payouts/3']);
  });

  testWidgets('tài khoản cũ dạng chữ: nhắc nhập lại theo 3 ô; thưởng / trừ', (
    tester,
  ) async {
    final repository = FakeIncomeRepository({
      ...incomeJson(),
      'user_bank': 'VCB 0123 Nguyen A',
      'adjustments': [
        {
          'id': 1,
          'ctv_id': 7,
          'amount': -5000,
          'note': '',
          'batch_id': null,
          'by_name': 'Kế toán',
          'created_at': '2026-12-01T09:00:00+07:00',
        },
      ],
    });
    await _open(tester, repository);

    expect(
      find.text(
        'Đang lưu: “VCB 0123 Nguyen A”. Nhập lại theo 3 ô để kế toán '
        'chuyển nhanh, đúng.',
      ),
      findsOneWidget,
    );
    expect(find.text('Thưởng / trừ chờ trả'), findsOneWidget);
    expect(find.text('Trừ'), findsOneWidget);
    expect(find.text('-5.000đ'), findsOneWidget);
  });

  testWidgets('không tràn ở bề rộng 360 khi chữ to 1.3', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = FakeIncomeRepository(
      incomeJson(
        bank: {'name': 'Vietcombank', 'no': '0123456789', 'owner': 'NGUYEN A'},
        payouts: [payoutJson()],
      ),
    );
    await _open(tester, repository, size: const Size(360, 800));

    expect(tester.takeException(), isNull);
    expect(find.text('Chủ tài khoản'), findsOneWidget);
  });
}
