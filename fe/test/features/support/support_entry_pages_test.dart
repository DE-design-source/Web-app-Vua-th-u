import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/features/account/pages/account_page.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_account_page.dart';
import 'package:buildmap/features/income/income_controller.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/features/income/pages/income_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../account/fake_account_repository.dart';
import '../contractor/contractor_json.dart';
import '../contractor/fake_contractor_repository.dart';
import '../contractor/fake_contractor_settings_store.dart';
import '../contractor/pages/home_harness.dart';
import '../dossier/dossier_page_harness.dart';
import '../dossier/fake_dossier_repository.dart';
import '../income/fake_income_repository.dart';

Future<void> _pump(WidgetTester tester, Widget page, List<String> pushed) =>
    pumpHomePage(tester, page, pushed: pushed);

Future<SessionController> _session() async {
  final api = signedInServer().client();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: FakeSessionStore(token: 'tok'),
  );
  await session.start();
  return session;
}

void main() {
  testWidgets('hồ sơ chờ duyệt: "Hỏi về hồ sơ này" mở câu hỏi về hồ sơ', (
    tester,
  ) async {
    final routes = <String>[];
    final repo = FakeDossierRepository()
      ..detailData = () => detailJson(status: 'cho_duyet', editable: false);
    await openDossierPage(
      tester,
      repository: repo,
      routes: routes,
      size: const Size(390, 3000),
    );
    await tester.tap(find.text('Hỏi về hồ sơ này'));
    await tester.pumpAndSettle();
    expect(routes, ['/support/new?topic=ho_so&house=12']);
  });

  testWidgets('hồ sơ nháp không có nút hỏi', (tester) async {
    await openDossierPage(tester);
    expect(find.text('Hỏi về hồ sơ này'), findsNothing);
  });

  testWidgets('Thu nhập: "Hỏi về chuyển tiền" mở câu hỏi chủ đề tiền', (
    tester,
  ) async {
    final pushed = <String>[];
    await _pump(
      tester,
      IncomePage(
        controller: IncomeController<IncomeModel>(
          FakeIncomeRepository(incomeJson()).income,
        ),
        config: AppConfigModel.fromJson(configJson),
      ),
      pushed,
    );
    await tester.tap(find.text('Hỏi về chuyển tiền'));
    await tester.pumpAndSettle();
    expect(pushed, ['/support/new?topic=tien']);
  });

  testWidgets('Tài khoản CTV: dòng "Hỗ trợ, hỏi đáp" mở danh sách', (
    tester,
  ) async {
    final session = await _session();
    final pushed = <String>[];
    await _pump(
      tester,
      AccountPage(
        session: session,
        controller: AccountController(FakeAccountRepository(), session),
      ),
      pushed,
    );
    expect(find.text('Cách dùng app, câu hỏi thường gặp'), findsOneWidget);
    await tester.tap(find.text('Hỗ trợ, hỏi đáp'));
    await tester.pumpAndSettle();
    expect(pushed, ['/support']);
  });

  testWidgets('nhà thầu chưa xác minh: hỏi tiến độ, dòng hỏi đáp', (
    tester,
  ) async {
    final repo = FakeContractorRepository()
      ..homeData = NtHome.fromJson({
        ...ntHomeJson(),
        'profile': {...ntProfileJson(), 'verified': false},
      });
    final pushed = <String>[];
    await _pump(
      tester,
      ContractorAccountPage(
        repo: repo,
        session: await _session(),
        settings: FakeContractorSettingsStore(),
      ),
      pushed,
    );
    expect(find.text('Đang xác minh tài khoản'), findsOneWidget);
    expect(find.text('Xác minh xong mới hiện ở Khám phá'), findsOneWidget);
    await tester.tap(find.text('Hỏi tiến độ xác minh'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quay lại'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hỗ trợ, hỏi đáp'));
    await tester.pumpAndSettle();
    expect(pushed, ['/support/new?topic=xac_minh', '/support']);
  });

  testWidgets('nhà thầu đã xác minh: không có hộp xác minh', (tester) async {
    await _pump(
      tester,
      ContractorAccountPage(
        repo: FakeContractorRepository(),
        session: await _session(),
        settings: FakeContractorSettingsStore(),
      ),
      [],
    );
    expect(find.text('Đang xác minh tài khoản'), findsNothing);
    expect(find.text('Hỗ trợ, hỏi đáp'), findsOneWidget);
  });
}
