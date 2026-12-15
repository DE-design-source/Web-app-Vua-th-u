import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';
import '../dossier_page_harness.dart';
import '../fake_dossier_repository.dart';

/// Hồ sơ vừa gửi, còn sửa ảnh tới [until] (null: không có hạn).
Map<String, Object?> Function() _sent(DateTime? until) =>
    () => detailJson(
      status: 'cho_duyet',
      editable: false,
      editUntil: until?.toUtc().toIso8601String(),
    );

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('vừa gửi: bấm Sửa ảnh mới hiện nút thêm, xoá ảnh và video', (
    tester,
  ) async {
    final until = DateTime.now().add(const Duration(minutes: 40));
    final repository = FakeDossierRepository()..detailData = _sent(until);
    await openDossierPage(tester, repository: repository);

    expect(find.text('Sửa ảnh'), findsOneWidget);
    expect(
      find.text('Còn sửa được tới ${formatClock(until)}.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Xoá ảnh 1'), findsNothing);
    expect(find.text('Chụp thêm bằng camera'), findsNothing);
    expect(find.text('Quay video'), findsNothing);

    await _tap(tester, find.text('Sửa ảnh'));
    expect(find.text('Đã mở sửa ảnh: thêm, xoá ảnh và video.'), findsOneWidget);
    expect(find.text('Xong sửa ảnh'), findsOneWidget);
    expect(find.text('Chụp thêm bằng camera'), findsOneWidget);
    expect(find.text('Quay video'), findsOneWidget);

    await _tap(tester, find.byTooltip('Xoá ảnh 1'));
    await tester.tap(find.text('Xoá ảnh'));
    await tester.pumpAndSettle();
    expect(repository.calls, contains('deletePhoto 101'));
    expect(find.text('Đã xoá ảnh 1.'), findsOneWidget);

    await _tap(tester, find.text('Xong sửa ảnh'));
    expect(find.text('Đã xong sửa ảnh.'), findsOneWidget);
    expect(find.text('Chụp thêm bằng camera'), findsNothing);
  });

  testWidgets('hết hạn hoặc admin đã xử lý: báo đã khoá, không có nút', (
    tester,
  ) async {
    final repository = FakeDossierRepository()..detailData = _sent(null);
    await openDossierPage(tester, repository: repository);

    expect(find.text('Đã khoá sửa ảnh'), findsOneWidget);
    expect(find.text('Sửa ảnh'), findsNothing);
    expect(find.byTooltip('Xoá ảnh 1'), findsNothing);
  });

  testWidgets('đang sửa thì hết giờ: tự khoá và báo', (tester) async {
    final until = DateTime.now().add(const Duration(seconds: 2));
    final repository = FakeDossierRepository()..detailData = _sent(until);
    await openDossierPage(tester, repository: repository);

    await _tap(tester, find.text('Sửa ảnh'));
    expect(find.text('Chụp thêm bằng camera'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(
      find.text('Đã hết 1 tiếng sau khi gửi, đã khoá sửa ảnh.'),
      findsOneWidget,
    );
    expect(find.text('Đã khoá sửa ảnh'), findsOneWidget);
    expect(find.text('Chụp thêm bằng camera'), findsNothing);
  });

  testWidgets('máy chủ báo hết hạn khi xoá: báo lỗi và khoá', (tester) async {
    final until = DateTime.now().add(const Duration(minutes: 5));
    final repository = FakeDossierRepository()..detailData = _sent(until);
    await openDossierPage(tester, repository: repository);
    await _tap(tester, find.text('Sửa ảnh'));

    repository
      ..nextError = const ApiException(
        'Hồ sơ đã gửi quá 1 tiếng, không sửa ảnh được nữa.',
        status: 403,
      )
      ..detailData = _sent(null);
    await _tap(tester, find.byTooltip('Xoá ảnh 1'));
    await tester.tap(find.text('Xoá ảnh'));
    await tester.pumpAndSettle();

    expect(
      find.text('Hồ sơ đã gửi quá 1 tiếng, không sửa ảnh được nữa.'),
      findsOneWidget,
    );
    expect(find.text('Đã khoá sửa ảnh'), findsOneWidget);
    expect(find.byTooltip('Xoá ảnh 1'), findsNothing);
  });

  testWidgets('gửi duyệt xong: hộp báo nhắc sửa ảnh trong 1 tiếng', (
    tester,
  ) async {
    final repository = FakeDossierRepository()
      ..detailData = () => detailJson(kind: 'nha_pho', floors: 3);
    await openDossierPage(tester, repository: repository);

    await _tap(tester, find.text('Gửi duyệt'));
    expect(find.text('Gửi duyệt thành công'), findsOneWidget);
    expect(
      find.text('Bạn có thể sửa, bổ sung ảnh trong 1 tiếng.'),
      findsOneWidget,
    );
  });
}
