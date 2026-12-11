import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/widgets/dossier_videos.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_detail_photo.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../dossier_page_harness.dart';
import '../fake_dossier_repository.dart';

/// Hồ sơ còn sửa được, có một video.
Map<String, Object?> _withVideo() => {
  ...detailJson(),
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
};

void main() {
  test('cỡ video: KB làm tròn, MB dùng dấu phẩy thập phân', () {
    expect(videoSizeText(731136), '714 KB');
    expect(videoSizeText(1258291), '1,2 MB');
  });

  testWidgets('sửa rồi quay lại phải hỏi trước khi thoát', (tester) async {
    await openDossierPage(tester);

    await tester.enterText(
      find.descendant(
        of: find.widgetWithText(AppTextField, 'Địa chỉ công trình'),
        matching: find.byType(TextField),
      ),
      '99 Đường Mới',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Thoát khi chưa lưu?'), findsOneWidget);

    await tester.tap(find.text('Thoát'));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết hồ sơ'), findsNothing);
  });

  testWidgets('lưu nháp gọi máy chủ và báo đã lưu', (tester) async {
    final repository = await openDossierPage(tester);

    await tester.tap(find.text('Lưu nháp'));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('save'));
    expect(find.text('Đã lưu nháp.'), findsOneWidget);
  });

  testWidgets('xoá video phải hỏi lại', (tester) async {
    final repository = FakeDossierRepository()..detailData = _withVideo;
    await openDossierPage(tester, repository: repository);

    final delete = find.byTooltip('Xoá video 1');
    await tester.ensureVisible(delete);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text('Xoá video 1?'), findsOneWidget);

    await tester.tap(find.text('Xoá video'));
    await tester.pumpAndSettle();
    expect(repository.calls, contains('deleteVideo 5'));
  });

  testWidgets('chụp thêm bằng camera mở màn chụp của hồ sơ', (tester) async {
    final routes = <String>[];
    await openDossierPage(tester, routes: routes);

    final add = find.text('Chụp thêm bằng camera');
    await tester.ensureVisible(add);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();

    expect(routes, contains(AppRoutes.captureFor(12)));
  });

  testWidgets('tải lại lỗi khi đã có dữ liệu: báo lỗi và cho thử lại', (
    tester,
  ) async {
    final repository = await openDossierPage(tester);
    repository.nextError = const ApiException('Mất kết nối máy chủ');

    await tester.fling(
      find.byType(SingleChildScrollView),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Mất kết nối máy chủ'), findsOneWidget);

    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Mất kết nối máy chủ'), findsNothing);
  });

  testWidgets('ô AI đọc từ ảnh có ghi chú kiểm tra lại', (tester) async {
    await openDossierPage(
      tester,
      repository: FakeDossierRepository()
        ..detailData = () => {
          ...detailJson(),
          'ai_fields': ['address', 'stage'],
          'bad_fields': ['contractor_phone'],
        },
    );
    expect(find.text('AI đọc từ ảnh, kiểm tra lại'), findsOneWidget);
    expect(find.text('AI đoán'), findsOneWidget);
    expect(
      find.text('Số điện thoại chưa đúng: 10 số, bắt đầu bằng 0.'),
      findsOneWidget,
    );
  });

  testWidgets('bị trả lại: hộp báo admin, nút Gửi duyệt lại', (tester) async {
    final base = detailJson(status: 'tra_lai');
    await openDossierPage(
      tester,
      repository: FakeDossierRepository()
        ..detailData = () => {
          ...base,
          'house': {
            ...base['house']! as Map<String, Object?>,
            'note': 'Ảnh mờ, chụp lại',
          },
        },
    );
    expect(find.text('Admin trả lại, bạn cần sửa'), findsOneWidget);
    expect(find.text('Ảnh mờ, chụp lại'), findsOneWidget);
    expect(find.text('Gửi duyệt lại'), findsOneWidget);
  });

  testWidgets('bị từ chối: chỉ xem, có link Google Maps để chép', (
    tester,
  ) async {
    final base = detailJson(status: 'tu_choi', editable: false);
    await openDossierPage(
      tester,
      repository: FakeDossierRepository()
        ..detailData = () => {
          ...base,
          'house': {
            ...base['house']! as Map<String, Object?>,
            'lat': 16.05,
            'lng': 108.2,
            'province_name': 'TP. Đà Nẵng',
          },
        },
    );
    expect(find.text('Hồ sơ bị từ chối'), findsOneWidget);
    expect(find.text('Không có lý do.'), findsOneWidget);
    expect(find.text('Tỉnh, thành'), findsOneWidget);
    final copied = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map<Object?, Object?>)['text']);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final copy = find.text('Chép link');
    await tester.ensureVisible(copy);
    await tester.tap(copy);
    await tester.pump();
    await tester.pump();
    expect(copied, [
      'https://www.google.com/maps/search/?api=1&query=16.05,108.2',
    ]);
    expect(
      find.text('Đã chép link Google Maps, dán vào Zalo để gửi'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('màn xem ảnh khoá nút xoá khi đang bận', (tester) async {
    final repository = await openDossierPage(tester);
    final gate = Completer<void>();
    repository.saveGate = gate.future;

    await tester.tap(find.text('Lưu nháp'));
    await tester.pump();
    await tester.tap(find.byType(AppNumberedPhotoTile));
    await tester.pumpAndSettle();

    final button = find.widgetWithText(AppButton, 'Xoá ảnh 1');
    expect(tester.widget<AppButton>(button).onPressed, isNull);

    gate.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<AppButton>(button).onPressed, isNotNull);
  });
}
