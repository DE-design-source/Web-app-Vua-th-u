import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/widgets/dossier_form.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
