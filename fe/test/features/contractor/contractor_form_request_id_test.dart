import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_form_controller.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

ContractorFormController _create(FakeContractorRepository repo) =>
    ContractorFormController(repo, now: DateTime.utc(2026, 12, 5))
      ..setName('Nhà anh Hưng')
      ..setProvince('Đà Nẵng')
      ..setWard('Phường Hải Châu');

void main() {
  test(
    'tạo dự án gửi kèm request_id; bấm Lưu lại sau lỗi dùng lại cùng mã',
    () async {
      final repo = FakeContractorRepository()
        ..nextError = const ApiException('Hết giờ chờ');
      final c = _create(repo);

      expect(await c.save(), isNull);
      expect(await c.save(), isNotNull);

      final ids = repo.createRequestIds;
      expect(ids.length, 2);
      expect(ids.first, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(ids.last, ids.first);
    },
  );

  test('mỗi form một mã khác nhau', () async {
    final repo = FakeContractorRepository();
    await _create(repo).save();
    await _create(repo).save();
    expect(repo.createRequestIds.toSet().length, 2);
  });

  test('sửa dự án không gửi request_id', () async {
    final repo = FakeContractorRepository();
    final c = ContractorFormController(
      repo,
      project: NtProject.fromJson(ntProjectJson()),
      now: DateTime.utc(2026, 12, 5),
    )..setName('Tên mới');
    await c.save();
    expect(
      repo.projectInputs.single.toJson().containsKey('request_id'),
      isFalse,
    );
  });

  test('toJson chỉ có request_id khi có mã', () {
    expect(
      const NtProjectInput(name: 'A').toJson().containsKey('request_id'),
      isFalse,
    );
    expect(
      const NtProjectInput(name: 'A', requestId: 'abc').toJson()['request_id'],
      'abc',
    );
  });
}
