import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/widgets/home_site_row.dart';
import 'package:buildmap/features/contractor/widgets/project_sites_section.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';
import '../pages/home_harness.dart';

void main() {
  final site = NtSite.fromJson(ntSiteJson());
  const address = '45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng';

  Widget host(Widget child) => AppPage(
    title: 'Gốc',
    body: ListView(children: [child]),
  );

  group('HomeSiteRow', () {
    testWidgets('bấm vào dòng mở chi tiết công trình, đóng thì báo lại', (
      tester,
    ) async {
      final pushed = <String>[];
      var claimed = 0;
      var closed = 0;
      await pumpHomePage(
        tester,
        host(
          HomeSiteRow(
            site: site,
            cover: null,
            busy: false,
            onClaim: () => claimed++,
            onClosed: () => closed++,
          ),
        ),
        pushed: pushed,
      );
      await tester.tap(find.text(address));
      await tester.pumpAndSettle();
      expect(pushed, ['/nt/sites/88']);
      final route = ModalRoute.of(
        tester.element(find.text('Trang /nt/sites/88')),
      );
      expect(route?.settings.arguments, same(site));
      expect(claimed, 0);
      await tester.tap(find.text('Quay lại'));
      await tester.pumpAndSettle();
      expect(closed, 1);
    });

    testWidgets('nút Nhận vẫn nhận công trình, không mở chi tiết', (
      tester,
    ) async {
      final pushed = <String>[];
      var claimed = 0;
      await pumpHomePage(
        tester,
        host(
          HomeSiteRow(
            site: site,
            cover: null,
            busy: false,
            onClaim: () => claimed++,
          ),
        ),
        pushed: pushed,
      );
      await tester.tap(find.text('Nhận'));
      await tester.pumpAndSettle();
      expect(claimed, 1);
      expect(pushed, isEmpty);
    });
  });

  group('ProjectSitesSection', () {
    testWidgets('bấm vào công trình mở chi tiết với dữ liệu công trình', (
      tester,
    ) async {
      final pushed = <String>[];
      final shot = <NtSite>[];
      var closed = 0;
      await pumpHomePage(
        tester,
        host(
          ProjectSitesSection(
            sites: [site],
            cover: (_) => null,
            onShoot: shot.add,
            busy: false,
            onClosed: () => closed++,
          ),
        ),
        pushed: pushed,
      );
      await tester.tap(find.text(address));
      await tester.pumpAndSettle();
      expect(pushed, ['/nt/sites/88']);
      final route = ModalRoute.of(
        tester.element(find.text('Trang /nt/sites/88')),
      );
      expect(route?.settings.arguments, same(site));
      await tester.tap(find.text('Quay lại'));
      await tester.pumpAndSettle();
      expect(closed, 1);
      expect(shot, isEmpty);
    });

    testWidgets('nút máy ảnh vẫn chụp nhật ký, không mở chi tiết', (
      tester,
    ) async {
      final pushed = <String>[];
      final shot = <NtSite>[];
      await pumpHomePage(
        tester,
        host(
          ProjectSitesSection(
            sites: [site],
            cover: (_) => null,
            onShoot: shot.add,
            busy: false,
          ),
        ),
        pushed: pushed,
      );
      await tester.tap(find.byTooltip('Chụp nhật ký $address'));
      await tester.pumpAndSettle();
      expect(shot, [site]);
      expect(pushed, isEmpty);
    });
  });
}
