import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../dossier_page_harness.dart';
import '../fake_dossier_repository.dart';

Finder _field(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(TextField),
);

/// Máy chủ đã lưu tên nhà thầu nên không còn mục nào thiếu.
Map<String, Object?> _savedWithContractor() {
  final json = detailJson();
  return {
    ...json,
    'house': {
      ...dossierJson(kind: 'nha_pho', floors: 3),
      'contractor_name': 'Thiết Thạch',
    },
    'checklist': [
      {
        'key': 'contractor_name',
        'label': 'Tên nhà thầu',
        'ok': true,
        'message': '',
      },
    ],
    'todo': <Object>[],
  };
}

void main() {
  testWidgets('lưu xong máy chủ chuẩn hoá số tầng: quay lại không hỏi', (
    tester,
  ) async {
    await openDossierPage(tester);

    await tester.enterText(_field('Số tầng'), '0');
    await tester.tap(find.text('Lưu nháp'));
    await tester.pumpAndSettle();
    expect(find.text('Đã lưu nháp.'), findsOneWidget);
    expect(tester.widget<TextField>(_field('Số tầng')).controller?.text, '');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Thoát khi chưa lưu?'), findsNothing);
    expect(find.text('Chi tiết hồ sơ'), findsNothing);
  });

  testWidgets('gửi duyệt chưa đủ điều kiện: tải lại, số mục thiếu đúng', (
    tester,
  ) async {
    final repository = await openDossierPage(
      tester,
      repository: FakeDossierRepository()
        ..detailData = () => detailJson(kind: 'nha_pho', floors: 3),
    );
    expect(find.text('Còn 1 mục cần bổ sung'), findsOneWidget);

    await tester.enterText(_field('Tên nhà thầu'), 'Thiết Thạch');
    repository
      ..nextError = const ApiException(
        'Hồ sơ cần ít nhất 3 ảnh đạt.',
        code: 'not_submitted',
      )
      ..detailData = _savedWithContractor;
    await tester.tap(find.text('Gửi duyệt'));
    await tester.pumpAndSettle();

    expect(repository.calls.skipWhile((c) => c != 'submit'), [
      'submit',
      'detail',
    ]);
    expect(find.text('Hồ sơ cần ít nhất 3 ảnh đạt.'), findsNWidgets(2));
    expect(find.text('Còn 1 mục cần bổ sung'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Thoát khi chưa lưu?'), findsNothing);
    expect(find.text('Chi tiết hồ sơ'), findsNothing);
  });

  testWidgets('hồ sơ không còn (404): báo không tìm thấy, chỉ cho quay lại', (
    tester,
  ) async {
    final repository = FakeDossierRepository()
      ..nextError = const ApiException('Hồ sơ không tồn tại.', status: 404);
    await openDossierPage(tester, repository: repository);

    expect(find.text('Không tìm thấy hồ sơ'), findsOneWidget);
    expect(find.text('Thử lại'), findsNothing);

    await tester.tap(find.text('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết hồ sơ'), findsNothing);
  });
}
