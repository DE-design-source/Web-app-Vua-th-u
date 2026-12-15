import 'dart:typed_data';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_site_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import '../fake_gallery_saver.dart';

void main() {
  testWidgets('gửi nhật ký từ trang công trình: báo cáo ở lại, đóng báo cáo '
      'thì về trang trước công trình', (tester) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = FakeContractorRepository();
    final site = NtSite.fromJson(ntSiteJson());
    final controller = ContractorCaptureController(
      repository: repo,
      location: const FakeLocationService(),
      settings: FakeContractorSettingsStore(),
      gallery: FakeGallerySaver(),
      site: site,
    );
    final navigator = GlobalKey<NavigatorState>();
    Widget page(RouteSettings settings) => switch (settings.name) {
      final n when n == AppRoutes.ntCaptureForSite(site.id) =>
        ContractorCapturePage(
          repo: repo,
          location: const FakeLocationService(),
          site: site,
          controller: controller,
        ),
      final n => Text('Trang $n'),
    };
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        theme: AppTheme.light,
        home: const Scaffold(body: Text('Trang chủ giả')),
        onGenerateRoute: (settings) => MaterialPageRoute<Object?>(
          settings: settings,
          builder: (_) => page(settings),
        ),
      ),
    );
    var closed = 0;
    navigator.currentState
        ?.push(
          MaterialPageRoute<Object?>(
            builder: (_) => ContractorSitePage(repo: repo, site: site),
          ),
        )
        .then((_) => closed++)
        .ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chụp nhật ký hôm nay'));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    controller.addShot('a.jpg', Uint8List.fromList([1]), DateTime.utc(2026));
    await tester.pump();
    await tester.tap(find.textContaining('Xong'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tải lên 1 ảnh'));
    await tester.pumpAndSettle();

    expect(find.text('Trang ${AppRoutes.ntReport(5, 70)}'), findsOneWidget);
    expect(closed, 1, reason: 'trang công trình báo đã đóng để tab tải lại');
    navigator.currentState?.pop();
    await tester.pumpAndSettle();
    expect(find.byType(ContractorSitePage), findsNothing);
    expect(find.text('Trang chủ giả'), findsOneWidget);
  });
}
