import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_kinds.dart';
import 'package:buildmap/features/dossier/widgets/dossier_form.dart';
import 'package:buildmap/features/dossier/widgets/dossier_kind_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';

void main() {
  test('AI đọc xong: điền ô còn trống, giữ ô người dùng đã sửa', () {
    const before = DossierFields(
      address: '',
      contractorName: '',
      contractorPhone: '',
      floors: null,
      stage: '',
    );
    const after = DossierFields(
      address: '33 Trần Quang Diệu, Nhiêu Lộc',
      contractorName: 'CÔNG TY A',
      contractorPhone: '0909123456',
      floors: 6,
      stage: 'Xây phần thô',
    );
    final form = DossierFormState(before);
    addTearDown(form.dispose);
    form.contractorPhone.text = '0911222333';

    form.refill(before, after);

    expect(form.fields.address, '33 Trần Quang Diệu, Nhiêu Lộc');
    expect(form.fields.contractorName, 'CÔNG TY A');
    expect(form.fields.contractorPhone, '0911222333');
    expect(form.fields.floors, 6);
    expect(form.fields.stage, 'Xây phần thô');
  });

  test('loại công trình: đọc từ hồ sơ, đổi thì thành chưa lưu, lưu xong về bản máy chủ', () {
    const saved = DossierFields(
      address: '',
      contractorName: '',
      contractorPhone: '',
      floors: 2,
      stage: '',
      kind: 'nha_pho',
    );
    final form = DossierFormState(saved);
    addTearDown(form.dispose);
    expect(form.fields, saved);

    form.kind.value = 'biet_thu';
    expect(form.fields == saved, isFalse);
    expect(form.fields.toJson()['kind'], 'biet_thu');

    form.reset(saved);
    expect(form.fields.kind, 'nha_pho');
  });

  test('loại công trình: lấy danh sách máy chủ nếu có, không thì danh sách cố định', () {
    expect(dossierKindsFrom(const {}), dossierKinds);
    expect(dossierKinds.map((k) => k.key), [
      'nha_pho',
      'biet_thu',
      'nha_xuong',
      'can_ho',
      'toa_nha',
      'khac',
    ]);
    final config = AppConfigModel.fromJson({
      ...configJson,
      'kinds': [
        {'key': 'nha_pho', 'label': 'Nhà phố'},
        {'key': 'kho', 'label': 'Kho lạnh'},
      ],
    });
    expect(dossierKindsFrom(config.kinds).map((k) => k.label), [
      'Nhà phố',
      'Kho lạnh',
    ]);
    expect(AppConfigModel.fromJson(configJson).kinds, isEmpty);
  });

  testWidgets('ô chọn loại công trình: chọn nhãn, trả khoá', (tester) async {
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: DossierKindField(value: '', onChanged: (v) => picked = v),
        ),
      ),
    );
    expect(find.text('Loại công trình'), findsOneWidget);
    expect(find.text('Chọn loại công trình'), findsOneWidget);

    await tester.tap(find.text('Chọn loại công trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Căn hộ dịch vụ, chung cư mini').last);
    await tester.pumpAndSettle();

    expect(picked, 'can_ho');
  });

  testWidgets('ô chọn loại công trình: khoá lạ vẫn hiện, không mất giá trị', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: DossierKindField(value: 'kho_lanh', onChanged: (_) {}),
        ),
      ),
    );
    expect(find.text('kho_lanh'), findsOneWidget);
  });
}
