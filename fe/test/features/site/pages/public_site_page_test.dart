import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/site/pages/public_site_page.dart';
import 'package:buildmap/features/site/public_site_controller.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:buildmap/features/site/widgets/public_photo_viewer.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_site_repository.dart';

Future<List<Uri>> _open(
  WidgetTester tester, {
  VoidCallback? onLogin,
  int failures = 0,
  List<PublicSiteController>? created,
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeSiteRepository(
    const SiteMapModel(mine: [], others: [], dupDays: 30),
    failures: failures,
  );
  // Trang giữ controller và tự dispose khi đóng.
  final controller = PublicSiteController(repo, 41);
  created?.add(controller);
  final opened = <Uri>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: PublicSitePage(
        controller: controller,
        openUrl: (uri) async {
          opened.add(uri);
          return true;
        },
        onLogin: onLogin,
        now: () => DateTime.utc(2026, 12, 9, 5),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return opened;
}

final Finder _page = find.byType(Scrollable).first;

void main() {
  testWidgets('khách xem chi tiết: thông tin, ảnh, mời đăng nhập', (
    tester,
  ) async {
    var login = 0;
    await _open(tester, onLogin: () => login++);

    expect(find.text('Chi tiết công trình'), findsOneWidget);
    expect(
      find.text('TP. Hồ Chí Minh · Xây phần thô · chụp hôm qua'),
      findsOneWidget,
    );
    expect(find.text('Thông tin công trình'), findsOneWidget);
    expect(find.text('Thiết Thạch'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.byType(AppPhotoTile), findsNWidgets(2));

    await tester.scrollUntilVisible(
      find.text('Đăng nhập / Đăng ký CTV'),
      200,
      scrollable: _page,
    );
    await tester.ensureVisible(find.text('Đăng nhập / Đăng ký CTV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng nhập / Đăng ký CTV'));
    expect(login, 1);
  });

  testWidgets('bấm ảnh mở xem toàn màn hình', (tester) async {
    await _open(tester);
    await tester.tap(find.byType(AppPhotoTile).at(1));
    await tester.pumpAndSettle();
    expect(find.byType(PublicPhotoViewer), findsOneWidget);
    expect(find.text('2 / 2'), findsOneWidget);
  });

  testWidgets('Xem trên Google Maps theo toạ độ; đã đăng nhập thì không mời', (
    tester,
  ) async {
    final opened = await _open(tester);
    expect(find.text('Đăng nhập / Đăng ký CTV'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Xem trên Google Maps'),
      200,
      scrollable: _page,
    );
    await tester.tap(find.text('Xem trên Google Maps'));
    await tester.pumpAndSettle();
    expect(opened.single.host, 'www.google.com');
    expect(opened.single.queryParameters['query'], '10.78,106.69');
  });

  testWidgets('lỗi tải: báo lỗi, thử lại được', (tester) async {
    await _open(tester, failures: 1);
    expect(find.text('Chưa tải được'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Thông tin công trình'), findsOneWidget);
  });

  testWidgets('đóng trang thì dispose controller', (tester) async {
    final created = <PublicSiteController>[];
    await _open(tester, created: created);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(() => created.single.addListener(() {}), throwsFlutterError);
  });
}
