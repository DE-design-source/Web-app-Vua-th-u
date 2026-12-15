import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_projects_controller.dart';
import 'package:buildmap/features/contractor/contractor_report_controller.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/widgets/account_link_sheet.dart';
import 'package:buildmap/features/contractor/widgets/project_map.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';
import 'fake_contractor_settings_store.dart';

NtProject _at(int id, double lat, double lng) =>
    NtProject.fromJson({...ntProjectJson(id: id), 'lat': lat, 'lng': lng});

void main() {
  test('tin của hôm kia không ghi là Hôm qua', () {
    // Chụp 20:00 thứ Hai 07/12, xem 09:00 thứ Tư 09/12 (giờ Việt Nam).
    final at = DateTime.utc(2026, 12, 7, 13);
    expect(timeAgo(at, DateTime.utc(2026, 12, 9, 2)), '2 ngày trước');
  });

  test(
    'lời nhắn của nhật ký ngày khác ghi ngày chụp, không ghi hôm nay',
    () async {
      final repo = FakeContractorRepository()
        ..reportData = NtPublicReport.fromJson({
          ...ntPublicReportJson(),
          'taken_at': '2025-03-09T17:30:00+07:00',
        });
      final c = ContractorReportController(
        repo,
        FakeContractorSettingsStore(),
        projectId: 5,
        logId: 70,
        open: (_) async => true,
        copy: (_) async {},
      );
      addTearDown(c.dispose);
      await c.load();
      expect(
        c.greeting('Anh Hưng'),
        startsWith('Chào Anh Hưng, ngày 09/03/2025 đội thi công đã lắp'),
      );
    },
  );

  test('chưa có tên công ty: màn Dự án dùng tên người như Trang chủ', () async {
    final repo = FakeContractorRepository()
      ..homeData = NtHome.fromJson({
        ...ntHomeJson(),
        'profile': ntProfileJson(company: ''),
      });
    final c = ContractorProjectsController(repo);
    addTearDown(c.dispose);
    await c.load();
    expect(c.company, 'Trần Hùng');
  });

  testWidgets('chép link hồ sơ: câu báo không nằm dưới bảng trượt', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAccountLinkSheet(
                context,
                title: 'Hồ sơ năng lực',
                url: 'http://test/nt/9',
                text: 'Lời nhắn',
                open: (_) async => true,
                copy: (_) async {},
              ),
              child: const Text('Mở bảng'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở bảng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chép lời nhắn và link'));
    await tester.pumpAndSettle();
    // SnackBar của trang nằm dưới bảng trượt: câu báo phải ở ngay trong bảng.
    expect(
      find.descendant(
        of: find.byType(AccountLinkSheet),
        matching: find.textContaining('Đã chép lời nhắn'),
      ),
      findsOneWidget,
    );
  });

  group('bản đồ dự án', () {
    Future<void> pump(WidgetTester tester, List<NtProject> projects) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProjectMap(projects: projects, tileUrl: '', onOpen: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    MapCamera camera(WidgetTester tester) =>
        MapCamera.of(tester.element(find.byType(MarkerLayer)));

    testWidgets('có dự án đầu tiên thì bản đồ chuyển tới đó', (tester) async {
      await pump(tester, const []);
      await pump(tester, [_at(1, 16.06, 108.22)]);
      expect(camera(tester).center.latitude, closeTo(16.06, 0.05));
      expect(camera(tester).zoom, closeTo(13, 0.1));
    });

    testWidgets('dự án ở nhiều tỉnh: thấy đủ các ghim', (tester) async {
      final all = [_at(1, 16.06, 108.22), _at(2, 10.78, 106.7)];
      await pump(tester, all);
      for (final p in all) {
        expect(find.text(p.name), findsNWidgets(2));
        expect(
          camera(tester).visibleBounds.southWest.latitude,
          lessThan(p.lat ?? 0),
        );
        expect(
          camera(tester).visibleBounds.northEast.latitude,
          greaterThan(p.lat ?? 0),
        );
      }
    });

    testWidgets('tải lại mà điểm không đổi thì giữ chỗ đang xem', (
      tester,
    ) async {
      await pump(tester, [_at(1, 16.06, 108.22)]);
      await tester.drag(find.byType(FlutterMap), const Offset(0, 300));
      await tester.pumpAndSettle();
      final moved = camera(tester).center.latitude;
      await pump(tester, [_at(1, 16.06, 108.22)]);
      expect(camera(tester).center.latitude, moved);
    });
  });
}
