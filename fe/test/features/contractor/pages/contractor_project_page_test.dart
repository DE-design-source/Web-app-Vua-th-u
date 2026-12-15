import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_project_page.dart';
import 'package:buildmap/features/contractor/widgets/log_item.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import 'project_page_harness.dart';

Future<FakeContractorRepository> _open(
  WidgetTester tester, {
  FakeContractorRepository? repo,
  List<String>? routes,
  List<Object?>? arguments,
}) async {
  final r = repo ?? FakeContractorRepository();
  await openProjectPage(
    tester,
    (_) => ContractorProjectPage(repo: r, id: 5),
    routes: routes,
    arguments: arguments,
  );
  return r;
}

Future<void> _menu(WidgetTester tester, String item) async {
  await tester.tap(find.byTooltip('Thêm tùy chọn dự án Nhà phố Hải Châu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

/// Chi tiết có thêm một nhật ký cũ (id 69, không ảnh, không GPS).
Map<String, Object?> _twoLogs() {
  final base = ntDetailJson();
  return {
    ...base,
    'logs': [
      ntLogJson(),
      {
        ...ntLogJson(id: 69),
        'note': 'Đổ móng',
        'taken_at': '2026-12-01T08:00:00+07:00',
        'lat': null,
        'lng': null,
        'address': '',
        'media': <Object?>[],
      },
    ],
  };
}

void main() {
  test('giờ đầy đủ theo giờ Việt Nam có thứ', () {
    expect(
      logFullTime(DateTime.utc(2026, 12, 4, 10, 30)),
      'Thứ Sáu, 04/12/2026 · 17:30',
    );
  });

  testWidgets('hiện cập nhật mới nhất, tiến độ, số liệu, nút chụp nhật ký', (
    tester,
  ) async {
    await _open(tester);

    expect(find.text('Nhà phố Hải Châu'), findsWidgets);
    expect(find.text('Cập nhật mới nhất'), findsOneWidget);
    expect(find.text('Thứ Sáu, 04/12/2026 · 17:30'), findsOneWidget);
    expect(find.text('GPS'), findsOneWidget);
    expect(
      find.text('“Cốp pha, Cốt thép. Lắp cốp pha cột tầng 2”'),
      findsOneWidget,
    );
    expect(find.text('Xem video'), findsOneWidget);
    expect(find.text('Tiến độ công trình'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('Ảnh dự án'), findsOneWidget);
    expect(find.text('Chụp nhật ký hôm nay'), findsOneWidget);
    expect(find.text('Chia sẻ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nhật ký trước đây hiện ngày, việc đã làm', (tester) async {
    final repo = FakeContractorRepository()
      ..detailData = NtProjectDetail.fromJson(_twoLogs());
    await _open(tester, repo: repo);

    expect(find.text('Nhật ký trước đây'), findsOneWidget);
    expect(find.text('01/12'), findsOneWidget);
    expect(find.text('Đổ móng'), findsOneWidget);
    expect(find.byIcon(AppIcons.next), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ảnh bìa tràn viền: tình trạng, tên, địa chỉ, nút trên ảnh', (
    tester,
  ) async {
    await _open(tester);

    expect(find.byTooltip('Quay lại'), findsOneWidget);
    expect(find.text('Đang thi công'), findsOneWidget);
    expect(find.text('12 Lê Lợi, Phường Hải Châu, Đà Nẵng'), findsWidgets);
    expect(find.byTooltip('Chia sẻ dự án Nhà phố Hải Châu'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('Chia sẻ mở báo cáo nhật ký mới nhất', (tester) async {
    final routes = <String>[];
    await _open(tester, routes: routes);

    await tester.tap(find.text('Chia sẻ'));
    await tester.pumpAndSettle();

    expect(routes, ['/nt/projects/5/logs/70/report']);
  });

  testWidgets('Chụp nhật ký hôm nay mở camera rồi tải lại', (tester) async {
    final routes = <String>[];
    final repo = await _open(tester, routes: routes);

    await tester.tap(find.text('Chụp nhật ký hôm nay'));
    await tester.pumpAndSettle();

    expect(routes, ['/nt/projects/5/capture']);
    expect(repo.calls, ['project 5', 'project 5']);
  });

  testWidgets('đánh dấu hoàn thành phải xác nhận', (tester) async {
    final repo = await _open(tester);

    await _menu(tester, 'Đánh dấu Hoàn thành');
    expect(find.text('Đánh dấu hoàn thành?'), findsOneWidget);
    await tester.tap(find.text('Hoàn thành'));
    await tester.pumpAndSettle();

    expect(repo.calls, contains('updateProject 5 hoan_thanh'));
    expect(find.text('Đã lưu dự án.'), findsOneWidget);
  });

  testWidgets('dự án đã xong: ẩn nút chụp, chuyển về đang thi công', (
    tester,
  ) async {
    final repo = FakeContractorRepository()
      ..detailData = NtProjectDetail.fromJson(
        ntDetailJson(status: 'hoan_thanh'),
      );
    await _open(tester, repo: repo);

    expect(find.text('Chụp nhật ký hôm nay'), findsNothing);
    expect(find.text('Đã hoàn thành'), findsOneWidget);
    await _menu(tester, 'Chuyển về Đang thi công');

    expect(repo.calls, contains('updateProject 5 dang_thi_cong'));
  });

  testWidgets('Sửa dự án mở form sửa, gửi kèm dự án', (tester) async {
    final routes = <String>[];
    final arguments = <Object?>[];
    await _open(tester, routes: routes, arguments: arguments);

    await _menu(tester, 'Sửa dự án, tiến độ');

    expect(routes, ['/nt/projects/5/edit']);
    expect(arguments.single, isA<NtProject>().having((p) => p.id, 'id', 5));
  });

  testWidgets('xoá dự án phải xác nhận rồi quay lại', (tester) async {
    final repo = await _open(tester);

    await _menu(tester, 'Xoá dự án');
    expect(find.text('Xoá dự án Nhà phố Hải Châu?'), findsOneWidget);
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();

    expect(repo.calls, contains('deleteProject 5'));
    expect(find.text('Cập nhật mới nhất'), findsNothing);
    expect(find.text('Đã xoá dự án Nhà phố Hải Châu.'), findsOneWidget);
  });

  testWidgets('xoá dự án lỗi: báo lỗi, ở lại trang', (tester) async {
    final repo = await _open(tester);

    await _menu(tester, 'Xoá dự án');
    repo.nextError = const ApiException('Không xoá được dự án.');
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();

    expect(find.text('Không xoá được dự án.'), findsOneWidget);
    expect(find.text('Cập nhật mới nhất'), findsOneWidget);
  });

  testWidgets('đổi tình trạng lỗi thì báo lỗi', (tester) async {
    final repo = await _open(tester);

    await _menu(tester, 'Đánh dấu Hoàn thành');
    repo.nextError = const ApiException('Mất mạng.');
    await tester.tap(find.text('Hoàn thành'));
    await tester.pumpAndSettle();

    expect(find.text('Mất mạng.'), findsOneWidget);
    expect(find.text('Đã lưu dự án.'), findsNothing);
  });

  testWidgets('tùy chọn nhật ký: gửi báo cáo cho khách', (tester) async {
    final routes = <String>[];
    await _open(tester, routes: routes);

    await tester.tap(find.byTooltip('Tùy chọn nhật ký 04/12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi báo cáo cho khách'));
    await tester.pumpAndSettle();

    expect(routes, ['/nt/projects/5/logs/70/report']);
  });

  testWidgets('tùy chọn nhật ký: xoá phải xác nhận', (tester) async {
    final repo = await _open(tester);

    await tester.tap(find.byTooltip('Tùy chọn nhật ký 04/12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xoá nhật ký'));
    await tester.pumpAndSettle();
    expect(find.text('Xoá nhật ký này?'), findsOneWidget);
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();

    expect(repo.calls, contains('deleteLog 5 70'));
    expect(find.text('Đã xoá nhật ký.'), findsOneWidget);
  });

  testWidgets('chưa có nhật ký: hiện ảnh dự án, Chia sẻ nhắc chụp', (
    tester,
  ) async {
    final repo = FakeContractorRepository()
      ..detailData = NtProjectDetail.fromJson({
        ...ntDetailJson(),
        'logs': <Object?>[],
      });
    await _open(tester, repo: repo);

    expect(find.text('Ảnh dự án'), findsOneWidget);
    await tester.tap(find.text('Chia sẻ'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Chưa có nhật ký. Chụp nhật ký hôm nay rồi gửi báo cáo cho khách.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('bấm ảnh mở xem ảnh lớn: số ảnh, tên dự án, thông tin nhật ký', (
    tester,
  ) async {
    await _open(tester);

    await tester.tap(find.text('Xem 1 ảnh').first);
    await tester.pumpAndSettle();

    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.text('Nhà phố Hải Châu · 04/12'), findsOneWidget);
    expect(find.textContaining('04/12/2026 ·'), findsOneWidget);
    expect(find.byTooltip('Đóng'), findsOneWidget);
    expect(find.byTooltip('Ảnh trước'), findsNothing);
    expect(find.byTooltip('Ảnh tiếp theo'), findsNothing);
  });

  testWidgets('Xem video mở link đã ký bằng ứng dụng ngoài', (tester) async {
    final platform = mockProjectPlatform(tester);
    await _open(tester);

    await tester.tap(find.text('Xem video'));
    await tester.pumpAndSettle();

    expect(platform.launched, ['http://test/api/v1/nt/videos/32?e=1&s=x']);
  });

  testWidgets('không mở được video thì báo lỗi', (tester) async {
    mockProjectPlatform(tester, opened: false);
    await _open(tester);

    await tester.tap(find.text('Xem video'));
    await tester.pumpAndSettle();

    expect(find.text('Không mở được video.'), findsOneWidget);
  });

  testWidgets('đã có chi tiết mà kéo tải lại lỗi: báo lỗi, giữ nội dung', (
    tester,
  ) async {
    final repo = await _open(tester);
    repo.nextError = const ApiException('Mất mạng.');

    final refresh = tester.widget<RefreshIndicator>(
      find.byType(RefreshIndicator),
    );
    await refresh.onRefresh();
    await tester.pumpAndSettle();

    expect(find.text('Mất mạng.'), findsOneWidget);
    expect(find.text('Cập nhật mới nhất'), findsOneWidget);
  });

  testWidgets('lỗi tải: hiện câu báo và thử lại', (tester) async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Không thấy dự án');
    await _open(tester, repo: repo);

    expect(find.text('Không thấy dự án'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();

    expect(find.text('Cập nhật mới nhất'), findsOneWidget);
  });
}
