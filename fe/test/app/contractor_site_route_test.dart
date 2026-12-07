import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_router.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_site_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../features/contractor/contractor_json.dart';
import '../features/contractor/fake_contractor_settings_store.dart';
import '../support/fakes.dart';
import 'contractor_shell_test.dart' show contractorServer;

void main() {
  testWidgets('route công trình Vua Thầu ghi nhận mở trang chi tiết', (
    tester,
  ) async {
    final deps = AppDeps(
      api: contractorServer().client(),
      store: FakeSessionStore(token: 'tok', role: 'nhathau'),
      location: const FakeLocationService(),
      contractorSettings: FakeContractorSettingsStore(),
      ntAutoCapture: false,
    );
    await tester.pumpWidget(BuildMapApp(deps: deps));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Navigator).first);
    Widget page(String name, [Object? arguments]) {
      final route = buildRoute(
        deps,
        RouteSettings(name: name, arguments: arguments),
      );
      return (route as MaterialPageRoute<Object?>).builder(context);
    }

    final site = NtSite.fromJson(ntSiteJson());
    expect(AppRoutes.ntSite(88), '/nt/sites/88');
    expect(
      page(AppRoutes.ntSite(88), site),
      isA<ContractorSitePage>().having((p) => p.site, 'công trình', site),
    );
    expect(
      page(AppRoutes.ntSite(88)),
      isA<ContractorSitePage>().having((p) => p.site.id, 'id', 88),
    );
  });
}
