import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/widgets/dossier_videos.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_detail_photo.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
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

  testWidgets('hồ sơ có video cũ: chỉ xem, phát được, không xoá, không quay', (
    tester,
  ) async {
    final launched = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    const launcher = MethodChannel('plugins.flutter.io/url_launcher');
    messenger.setMockMethodCallHandler(launcher, (call) async {
      final args = call.arguments as Map<Object?, Object?>;
      launched.add('${args['url']}');
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));
    final repository = FakeDossierRepository()..detailData = _withVideo;
    await openDossierPage(tester, repository: repository);

    final header = find.text('Video công trình · 1');
    await tester.ensureVisible(header);
    await tester.pumpAndSettle();
    expect(header, findsOneWidget);
    expect(find.text('1 · 714 KB'), findsOneWidget);
    expect(find.byTooltip('Xoá video 1'), findsNothing);
    expect(find.text('Quay video'), findsNothing);
    expect(find.text('tối đa 5'), findsNothing);
    expect(find.textContaining('cộng thêm'), findsNothing);

    await tester.tap(find.byIcon(AppIcons.playFill));
    await tester.pumpAndSettle();
    expect(launched, ['http://test/api/v1/videos/5?e=1&s=x']);
  });

  testWidgets('hồ sơ không có video: không hiện mục Video công trình', (
    tester,
  ) async {
    await openDossierPage(tester);
    expect(find.textContaining('Video công trình'), findsNothing);
    expect(find.text('Quay video'), findsNothing);
    expect(find.textContaining('Thưởng video'), findsNothing);
  });

  testWidgets('lưu nháp lỗi thì báo câu lỗi của máy chủ', (tester) async {
    final repository = await openDossierPage(tester);
    repository.nextError = const ApiException('Hồ sơ đã khoá.');

    await tester.tap(find.text('Lưu nháp'));
    await tester.pumpAndSettle();

    expect(find.text('Đã lưu nháp.'), findsNothing);
    // Dưới nút và trong câu báo nổi.
    expect(find.text('Hồ sơ đã khoá.'), findsNWidgets(2));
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
          'ai_fields': ['address'],
        },
    );
    expect(find.text('AI đọc từ ảnh, kiểm tra lại cho đúng.'), findsOneWidget);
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
