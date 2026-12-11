import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/ui/app_detail_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../dossier_page_harness.dart';
import '../fake_dossier_repository.dart';

const _open = openDossierPage;

/// Hồ sơ đã gửi: có giai đoạn, số tầng, video, nhật ký; không sửa được.
Map<String, Object?> _sentDetail() {
  final base = detailJson(status: 'cho_duyet', editable: false);
  return {
    ...base,
    'house': {
      ...base['house']! as Map<String, Object?>,
      'stage': 'Xây phần thô',
      'floors': 3,
    },
    'videos': [
      {
        'id': 5,
        'house_id': 12,
        'mime': 'video/mp4',
        'size': 731136,
        'created_at': '2026-12-01T10:00:00+07:00',
        'src': '/api/v1/videos/5?e=1&s=x',
      },
    ],
    'steps': [
      {
        'title': 'Tải ảnh lên',
        'who': 'Cộng tác viên',
        'state': 'done',
        'at': '',
        'hint': '',
      },
      {
        'title': 'Admin duyệt',
        'who': 'Admin',
        'state': 'current',
        'at': '',
        'hint': 'Đang chờ duyệt',
      },
    ],
    'logs': [
      {
        'id': 1,
        'house_id': 12,
        'batch_id': null,
        'user_name': 'Cộng tác viên',
        'action': 'Gửi duyệt',
        'note': '',
        'at': '2026-12-01T10:00:00+07:00',
      },
    ],
  };
}

void main() {
  testWidgets('hiện địa chỉ, ảnh cần xem và số mục cần bổ sung', (
    tester,
  ) async {
    final base = detailJson();
    final repository = FakeDossierRepository()
      ..detailData = () => {
        ...base,
        'issues': [
          {
            'index': 1,
            'problems': ['Không có vị trí'],
          },
        ],
      };
    await _open(tester, repository: repository);

    expect(find.text('Chi tiết hồ sơ'), findsOneWidget);
    expect(find.text('HS-00012'), findsWidgets);
    expect(find.text('12 Lê Lợi, Đà Nẵng'), findsWidgets);
    expect(find.text('ẢNH · 0/1 ĐẠT'), findsOneWidget);
    expect(find.text('AI phản hồi: 2 điểm cần xem'), findsOneWidget);
    expect(
      find.text('Ảnh 1: Không có vị trí — xoá và chụp lại'),
      findsOneWidget,
    );
    expect(find.text('Cần thêm 5 ảnh đạt (tối thiểu 5)'), findsOneWidget);
    expect(find.text('Thiếu tên nhà thầu'), findsOneWidget);
    expect(find.text('TIỀN DỰ KIẾN'), findsOneWidget);
    expect(find.text('THÔNG TIN CÔNG TRÌNH'), findsOneWidget);
    expect(find.text('Còn 1 mục cần bổ sung'), findsOneWidget);
    expect(find.text('Lưu nháp'), findsOneWidget);
    expect(find.text('Gửi duyệt'), findsOneWidget);
  });

  testWidgets('gửi duyệt chưa đủ điều kiện: hiện lý do máy chủ báo', (
    tester,
  ) async {
    final repository = await _open(tester);
    repository.nextError = const ApiException(
      'Chưa gửi được: thiếu SĐT nhà thầu.',
      code: 'not_submitted',
    );

    await tester.tap(find.text('Gửi duyệt'));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('submit'));
    expect(find.text('Chưa gửi được: thiếu SĐT nhà thầu.'), findsOneWidget);
  });

  testWidgets('xoá ảnh phải hỏi lại', (tester) async {
    final repository = await _open(tester);

    await tester.tap(find.byTooltip('Xoá ảnh 1'));
    await tester.pumpAndSettle();
    expect(find.text('Xoá ảnh 1?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(repository.calls, isNot(contains('deletePhoto 101')));

    await tester.tap(find.byTooltip('Xoá ảnh 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xoá ảnh'));
    await tester.pumpAndSettle();
    expect(repository.calls, contains('deletePhoto 101'));
  });

  testWidgets('bấm ảnh mở màn xem ảnh có lý do lỗi và nút xoá', (tester) async {
    await _open(tester);

    await tester.tap(find.byType(AppNumberedPhotoTile));
    await tester.pumpAndSettle();

    expect(find.text('Ảnh 1 / 1'), findsOneWidget);
    expect(find.text('Không có vị trí'), findsOneWidget);
    expect(find.text('Xoá ảnh 1'), findsOneWidget);
  });

  testWidgets('thu gọn ảnh rồi xem lại ảnh lớn', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Thu gọn ảnh'));
    await tester.pumpAndSettle();
    expect(find.text('Xem ảnh lớn'), findsOneWidget);
    await tester.tap(find.text('Xem ảnh lớn'));
    await tester.pumpAndSettle();
    expect(find.text('Thu gọn ảnh'), findsOneWidget);
  });

  testWidgets('hồ sơ đã gửi: tiến độ, video, lịch sử; không có thanh nút', (
    tester,
  ) async {
    final repository = FakeDossierRepository()..detailData = _sentDetail;
    await _open(tester, repository: repository);

    expect(find.text('Xây phần thô'), findsWidgets);
    expect(find.text('· 3 tầng'), findsOneWidget);
    expect(find.text('Mốc 1/2'), findsOneWidget);
    expect(find.text('Tiếp theo: Hoàn thiện'), findsOneWidget);
    expect(find.text('1 · 714 KB'), findsOneWidget);
    expect(find.text('Thưởng video +10.000đ (đã có video)'), findsOneWidget);
    expect(find.text('TIẾN TRÌNH DUYỆT'), findsOneWidget);
    expect(find.text('Đã gửi, đang chờ admin duyệt'), findsOneWidget);
    expect(find.text('SỐ TIỀN HỒ SƠ'), findsOneWidget);
    expect(find.text('AI kiểm tra: tất cả đều đạt'), findsOneWidget);
    expect(find.text('Số tầng'), findsOneWidget);
    expect(find.text('Nhà thầu'), findsOneWidget);
    expect(find.text('Admin duyệt'), findsOneWidget);
    expect(find.text('Lịch sử (1)'), findsOneWidget);
    expect(find.textContaining('AI phản hồi'), findsNothing);
    expect(find.text('Gửi duyệt'), findsNothing);
    expect(find.text('Lưu nháp'), findsNothing);
    expect(find.byTooltip('Xoá ảnh 1'), findsNothing);
  });

  for (final dark in [false, true]) {
    for (final scale in [1.0, 1.3]) {
      for (final sent in [false, true]) {
        testWidgets(
          'không tràn ở bề rộng 360, cỡ chữ $scale, đã gửi: $sent, tối: $dark',
          (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            final repository = FakeDossierRepository();
            if (sent) repository.detailData = _sentDetail;
            await _open(
              tester,
              repository: repository,
              size: const Size(360, 800),
              theme: dark ? AppTheme.dark : AppTheme.light,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('chọn giai đoạn thì thẻ tiến độ đổi ngay, chưa cần lưu', (
    tester,
  ) async {
    await _open(tester);
    expect(find.textContaining('Mốc'), findsNothing);

    final choice = find.text('Hoàn thiện');
    await tester.ensureVisible(choice);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    expect(find.text('Mốc 2/2'), findsOneWidget);
    expect(find.text('Đã bàn giao'), findsOneWidget);

    final earlier = find.text('Xây phần thô').last;
    await tester.ensureVisible(earlier);
    await tester.tap(earlier);
    await tester.pumpAndSettle();
    expect(find.text('Mốc 1/2'), findsOneWidget);
    expect(find.text('Đang thi công'), findsOneWidget);
    expect(find.text('Tiếp theo: Hoàn thiện'), findsOneWidget);
  });
}
