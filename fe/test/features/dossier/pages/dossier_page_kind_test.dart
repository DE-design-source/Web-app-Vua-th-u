import 'package:buildmap/features/dossier/widgets/dossier_kind_field.dart';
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

Future<void> _pickKind(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.byType(DossierKindField));
  await tester.tap(find.byType(DossierKindField));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('hiện loại công trình đã lưu bằng nhãn tiếng Việt', (
    tester,
  ) async {
    await openDossierPage(
      tester,
      repository: FakeDossierRepository()
        ..detailData = () => detailJson(kind: 'nha_xuong', floors: 2),
    );

    expect(find.text('Loại công trình'), findsOneWidget);
    expect(find.text('Nhà xưởng, kho'), findsOneWidget);
  });

  testWidgets('chọn loại công trình, nhập số tầng rồi gửi: gửi kèm kind', (
    tester,
  ) async {
    final repository = await openDossierPage(tester);
    expect(find.text('Chọn loại công trình'), findsOneWidget);

    await _pickKind(tester, 'Biệt thự');
    await tester.enterText(_field('Số tầng'), '4');
    await tester.tap(find.text('Gửi duyệt'));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('submit'));
    expect(repository.sent?.kind, 'biet_thu');
    expect(repository.sent?.floors, 4);
    expect(repository.sent?.toJson()['kind'], 'biet_thu');
    expect(find.text('Gửi duyệt thành công'), findsOneWidget);
  });

  testWidgets('thiếu loại công trình và số tầng: chặn gửi, cuộn tới ô', (
    tester,
  ) async {
    final repository = await openDossierPage(tester);
    expect(
      tester.getTopLeft(find.byType(DossierKindField)).dy,
      greaterThan(844),
    );

    await tester.tap(find.text('Gửi duyệt'));
    await tester.pumpAndSettle();

    expect(repository.calls, isNot(contains('submit')));
    expect(
      find.text('Chọn loại công trình và số tầng trước khi gửi duyệt.'),
      findsNWidgets(2),
    );
    expect(find.text('Chọn loại công trình'), findsWidgets);
    expect(find.text('Nhập số tầng'), findsOneWidget);
    final top = tester.getTopLeft(find.byType(DossierKindField)).dy;
    expect(top, inInclusiveRange(0, 700));
  });

  testWidgets('chọn loại nhưng số tầng 0: vẫn chặn, nêu số tầng', (
    tester,
  ) async {
    final repository = await openDossierPage(tester);

    await _pickKind(tester, 'Nhà phố');
    await tester.enterText(_field('Số tầng'), '0');
    await tester.tap(find.text('Gửi duyệt'));
    await tester.pumpAndSettle();

    expect(repository.calls, isNot(contains('submit')));
    expect(find.text('Nhập số tầng trước khi gửi duyệt.'), findsNWidgets(2));
  });

  testWidgets('lưu nháp không bắt chọn loại công trình', (tester) async {
    final repository = await openDossierPage(tester);

    await tester.tap(find.text('Lưu nháp'));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('save'));
    expect(repository.sent?.kind, '');
    expect(find.text('Đã lưu nháp.'), findsOneWidget);
  });
}
