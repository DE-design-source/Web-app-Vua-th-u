import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_gate.dart';
import 'package:buildmap/app/app_router.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_account_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_logo_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_pin_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_profile_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_project_form_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_project_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_report_page.dart';
import 'package:buildmap/features/income/pages/income_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../features/contractor/contractor_json.dart';
import '../features/contractor/fake_contractor_settings_store.dart';
import '../support/fakes.dart';
import 'contractor_shell_test.dart' show contractorServer;

/// Mở app đã đăng nhập; trả về hàm dựng trang của một route (không đẩy route).
Future<Widget Function(String, [Object?])> _open(
  WidgetTester tester,
  FakeServer server, {
  required String role,
}) async {
  final deps = AppDeps(
    api: server.client(),
    store: FakeSessionStore(token: 'tok', role: role),
    location: const FakeLocationService(),
    contractorSettings: FakeContractorSettingsStore(),
    ntAutoCapture: false,
    ctvAutoCapture: false,
  );
  await tester.pumpWidget(BuildMapApp(deps: deps));
  await tester.pumpAndSettle();
  final context = tester.element(find.byType(Navigator).first);
  return (name, [arguments]) {
    final route = buildRoute(
      deps,
      RouteSettings(name: name, arguments: arguments),
    );
    return (route as MaterialPageRoute<Object?>).builder(context);
  };
}

Widget _unwrap(Widget page, WidgetTester tester) => page is Builder
    ? page.builder(tester.element(find.byType(Navigator).first))
    : page;

void main() {
  testWidgets('nhà thầu: mỗi route /nt mở đúng trang', (tester) async {
    final page = await _open(tester, contractorServer(), role: 'nhathau');
    final project = NtProject.fromJson(ntProjectJson(id: 5));
    expect(page(AppRoutes.ntCapture), isA<ContractorCapturePage>());
    expect(
      page(AppRoutes.ntCaptureFor(5)),
      isA<ContractorCapturePage>().having((p) => p.projectId, 'id', 5),
    );
    expect(
      page(AppRoutes.ntCaptureForSite(88)),
      isA<ContractorCapturePage>()
          .having((p) => p.site?.id, 'công trình', 88)
          .having((p) => p.projectId, 'chưa có dự án', isNull),
    );
    expect(
      page(AppRoutes.ntProject(5)),
      isA<ContractorProjectPage>().having((p) => p.id, 'id', 5),
    );
    expect(
      page(AppRoutes.ntProjectNew),
      isA<ContractorProjectFormPage>().having((p) => p.project, 'mới', isNull),
    );
    expect(
      page(AppRoutes.ntProjectEdit(5), project),
      isA<ContractorProjectFormPage>().having((p) => p.project, 'sửa', project),
    );
    expect(page(AppRoutes.ntProjectEdit(5)), isA<ContractorProjectPage>());
    expect(
      page(AppRoutes.ntReport(5, 70), 3),
      isA<ContractorReportPage>()
          .having((p) => p.projectId, 'dự án', 5)
          .having((p) => p.logId, 'nhật ký', 70)
          .having((p) => p.uploaded, 'số ảnh', 3),
    );
    expect(page(AppRoutes.ntProfile), isA<ContractorProfilePage>());
    expect(page(AppRoutes.ntLogo), isA<ContractorLogoPage>());
    expect(
      page(AppRoutes.ntPin, const LatLng(16, 108)),
      isA<ContractorPinPage>().having(
        (p) => p.initial,
        'ghim',
        const LatLng(16, 108),
      ),
    );
    expect(
      _unwrap(page(AppRoutes.ntAccount), tester),
      isA<ContractorAccountPage>(),
    );
    expect(page('/nt/la'), isA<AppGate>());
  });

  testWidgets('nhà thầu không mở được trang của CTV', (tester) async {
    final page = await _open(tester, contractorServer(), role: 'nhathau');
    expect(page(AppRoutes.income), isA<AppGate>());
    expect(page(AppRoutes.capture), isA<AppGate>());
    expect(page(AppRoutes.income), isNot(isA<IncomePage>()));
  });

  testWidgets('CTV không mở được trang của nhà thầu', (tester) async {
    final page = await _open(tester, signedInServer(), role: 'ctv');
    expect(page(AppRoutes.ntProject(5)), isA<AppGate>());
    expect(page(AppRoutes.ntCapture), isA<AppGate>());
    expect(page(AppRoutes.income), isA<IncomePage>());
  });
}
