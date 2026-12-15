import 'package:buildmap/features/contractor/contractor_form_address.dart';
import 'package:buildmap/features/contractor/contractor_form_controller.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

const _address = '45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng';

/// Dự án tạo từ công trình CTV: chỉ có địa chỉ 1 dòng và tỉnh, không có phường, số nhà.
Map<String, Object?> _claimed() => {
  ...ntProjectJson(),
  'address': _address,
  'ward': '',
  'street': '',
  'house_id': 88,
};

ContractorFormController _edit(
  FakeContractorRepository repo,
  Map<String, Object?> json,
) => ContractorFormController(
  repo,
  project: NtProject.fromJson(json),
  now: DateTime.utc(2026, 12, 14),
);

void main() {
  test('tách số nhà, tên đường từ địa chỉ 1 dòng', () {
    expect(ntStreetOf(_address), '45 Nguyễn Văn Linh');
    expect(
      ntStreetOf('Số 5 ngõ 3, đường Láng, Phường Láng, Hà Nội'),
      'Số 5 ngõ 3, đường Láng',
    );
    expect(ntStreetOf('Phường Thanh Khê, Đà Nẵng'), '');
    expect(ntStreetOf('Đà Nẵng'), '');
  });

  test(
    'dự án từ công trình CTV: chỉ sửa tiến độ thì gửi lại địa chỉ cũ',
    () async {
      final repo = FakeContractorRepository();
      final c = _edit(repo, _claimed());
      expect(c.preview, _address, reason: 'form hiện địa chỉ đang lưu');
      expect(c.isDirty, isFalse);
      c.setProgress(60);
      expect(await c.save(), isNotNull, reason: 'không bắt chọn phường');
      final json = repo.projectInputs.single.toJson();
      expect(json['address'], _address);
      expect(json['province'] ?? '', '');
      expect(json['ward'] ?? '', '');
      expect(json['progress'], 60);
      // Máy chủ thấy địa chỉ không đổi thì giữ nguyên toạ độ.
      expect(json.containsKey('lat'), isFalse);
    },
  );

  test('dự án đủ tỉnh, phường: sửa tên cũng không đụng địa chỉ', () async {
    final repo = FakeContractorRepository();
    final c = _edit(repo, ntProjectJson())..setName('Tên mới');
    await c.save();
    final json = repo.projectInputs.single.toJson();
    expect(json['address'], '12 Lê Lợi, Phường Hải Châu, Đà Nẵng');
    expect(json['ward'] ?? '', '');
  });

  test('chỉ bổ sung phường còn thiếu: giữ số nhà và ghim đã lưu', () async {
    final repo = FakeContractorRepository();
    final c = _edit(repo, _claimed());
    expect(c.street, '45 Nguyễn Văn Linh');
    c.setWard('Phường Thanh Khê');
    await c.save();
    final json = repo.projectInputs.single.toJson();
    expect(json['street'], '45 Nguyễn Văn Linh');
    expect(json['ward'], 'Phường Thanh Khê');
    expect(json['lat'], 16.06);
    expect(json['lng'], 108.22);
  });

  test('sửa số nhà mà dự án chưa có phường thì vẫn phải chọn phường', () async {
    final repo = FakeContractorRepository();
    final c = _edit(repo, _claimed())..setStreet('47 Nguyễn Văn Linh');
    expect(await c.save(), isNull);
    expect(c.wardError, 'Cần phường / xã.');
    expect(repo.projectInputs, isEmpty);
  });

  test('đổi tỉnh, phường thì không mở lại chỗ ghim cũ', () async {
    final repo = FakeContractorRepository();
    final c = _edit(repo, ntProjectJson());
    expect(c.pinStart, const LatLng(16.06, 108.22));
    c
      ..setProvince('TP. Hồ Chí Minh')
      ..setWard('Phường Sài Gòn');
    expect(c.pinStart, isNull);
    await c.save();
    final json = repo.projectInputs.single.toJson();
    expect(json['province'], 'TP. Hồ Chí Minh');
    expect(json.containsKey('lat'), isFalse);
  });

  group('năm hoàn thành', () {
    Map<String, Object?> done() => ntProjectJson(
      status: 'hoan_thanh',
      finishedOn: '2026-03-01T00:00:00+07:00',
    );

    test(
      'sửa tên dự án đã xong: không gửi năm, ngày xong giữ nguyên',
      () async {
        final repo = FakeContractorRepository();
        await (_edit(repo, done())..setName('Tên mới')).save();
        final json = repo.projectInputs.single.toJson();
        expect(json['status'], 'hoan_thanh');
        expect(json.containsKey('finished_year'), isFalse);
      },
    );

    test('đổi năm, hoặc vừa chuyển sang hoàn thành thì gửi năm', () async {
      final repo = FakeContractorRepository();
      await (_edit(repo, done())..setYear(2024)).save();
      await (_edit(
        repo,
        ntProjectJson(),
      )..setStatus(NtStatus.hoanThanh)).save();
      expect(
        [for (final i in repo.projectInputs) i.toJson()['finished_year']],
        [2024, 2026],
      );
    });
  });
}
