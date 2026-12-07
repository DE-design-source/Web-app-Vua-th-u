import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_form_controller.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

final _now = DateTime.utc(2026, 12, 5);

ContractorFormController _create(FakeContractorRepository repo) =>
    ContractorFormController(repo, now: _now);

ContractorFormController _edit(
  FakeContractorRepository repo, {
  String status = 'dang_thi_cong',
  String? finishedOn,
  int? existingPhotos,
}) => ContractorFormController(
  repo,
  project: NtProject.fromJson(
    ntProjectJson(status: status, finishedOn: finishedOn),
  ),
  existingPhotos: existingPhotos,
  now: _now,
);

void _fill(ContractorFormController c) {
  c.setName('Nhà anh Hưng');
  c.setProvince('Đà Nẵng');
  c.setWard('Phường Hải Châu');
}

List<Uint8List> _photos(int n) => [
  for (var i = 0; i < n; i++) Uint8List.fromList([i]),
];

void main() {
  test('dự án mới: mặc định Đang thi công, năm nay, chưa đổi gì', () {
    final c = _create(FakeContractorRepository());
    expect(c.isEditing, isFalse);
    expect(c.status, NtStatus.dangThiCong);
    expect(c.year, 2026);
    expect(c.years.first, 2026);
    expect(c.years.last, 2011);
    expect(c.isDirty, isFalse);
    expect(c.preview, '');
  });

  test(
    'thiếu tên, tỉnh, phường thì báo lỗi từng ô, không gọi máy chủ',
    () async {
      final repo = FakeContractorRepository();
      final c = _create(repo);
      expect(await c.save(), isNull);
      expect(c.nameError, 'Cần tên dự án.');
      expect(c.provinceError, 'Cần tỉnh / thành phố.');
      expect(c.wardError, 'Cần phường / xã.');
      expect(repo.calls, isEmpty);

      c.setName('A');
      expect(c.nameError, isNull);
    },
  );

  test('đổi tỉnh thì xoá phường và ghim; đổi phường thì xoá ghim', () {
    final c = _create(FakeContractorRepository());
    _fill(c);
    c.setPin(const LatLng(16, 108));
    c.setProvince('TP. Hồ Chí Minh');
    expect(c.ward, '');
    expect(c.pin, isNull);
    c.setWard('Phường Sài Gòn');
    c.setPin(const LatLng(10, 106));
    c.setWard('Phường Khác');
    expect(c.pin, isNull);
    expect(c.preview, 'Phường Khác, TP. Hồ Chí Minh');
  });

  test(
    'tải danh sách tỉnh / phường; lỗi thì trả câu báo, lần sau tải lại',
    () async {
      final repo = FakeContractorRepository()
        ..nextError = const ApiException('Mất mạng');
      final c = _create(repo);
      expect(await c.loadDivisions(), 'Mất mạng');
      expect(c.provinceNames, isEmpty);
      expect(await c.loadDivisions(), '');
      expect(c.provinceNames, ['Đà Nẵng', 'TP. Hồ Chí Minh']);
      c.setProvince('Đà Nẵng');
      expect(c.wardNames, ['Phường Hải Châu', 'Phường Thanh Khê']);
      expect(await c.loadDivisions(), '');
      expect(repo.calls.where((x) => x == 'divisions').length, 2);
    },
  );

  test('bấm lại loại công trình đang chọn thì bỏ chọn', () {
    final c = _create(FakeContractorRepository());
    c.toggleKind('Biệt thự');
    expect(c.kind, 'Biệt thự');
    c.toggleKind('Biệt thự');
    expect(c.kind, '');
  });

  test('tạo dự án: gửi đủ trường, tải ảnh sau khi lưu, gộp câu báo', () async {
    final repo = FakeContractorRepository()
      ..uploadData = const NtUploadResult(
        logId: null,
        photos: 2,
        videos: 0,
        skipped: [],
        message: 'Đã thêm 2 ảnh.',
      );
    final c = _create(repo);
    _fill(c);
    c.setStreet(' 12 Lê Lợi ');
    c.toggleKind('Nhà phố');
    c.setPin(const LatLng(16.1, 108.2));
    expect(c.addPhotos(_photos(2)), '');
    final result = await c.save();

    expect(result?.message, 'Đã tạo dự án Nhà anh Hưng. Đã thêm 2 ảnh.');
    expect(result?.project.id, 5);
    expect(repo.calls, ['createProject Nhà anh Hưng', 'addProjectPhotos 5 2']);
    final json = repo.projectInputs.single.toJson();
    expect(json['street'], '12 Lê Lợi');
    expect(json['kind'], 'Nhà phố');
    expect(json['lat'], 16.1);
    expect(json.containsKey('progress'), isFalse);
    expect(repo.uploads.single.map((f) => f.name), [
      'du-an-1.jpg',
      'du-an-2.jpg',
    ]);
    expect(c.busy, NtFormBusy.none);
  });

  test('đã hoàn thành thì gửi năm hoàn thành', () async {
    final repo = FakeContractorRepository();
    final c = _create(repo);
    _fill(c);
    c.setStatus(NtStatus.hoanThanh);
    c.setYear(2020);
    await c.save();
    final json = repo.projectInputs.single.toJson();
    expect(json['status'], 'hoan_thanh');
    expect(json['finished_year'], 2020);
  });

  test('sửa dự án: lấy giá trị cũ, gửi tiến độ, đếm ảnh đã có', () async {
    final repo = FakeContractorRepository();
    final c = _edit(repo);
    expect(c.name, 'Nhà phố Hải Châu');
    expect(c.progress, 40);
    expect(c.pinStart, const LatLng(16.06, 108.22));
    expect(c.isDirty, isFalse);

    await c.start();
    expect(c.existingPhotos, 1);
    expect(c.room, 19);

    c.setProgress(60);
    expect(c.isDirty, isTrue);
    final result = await c.save();
    expect(result?.message, 'Đã lưu dự án.');
    expect(repo.calls.last, 'updateProject 5 dang_thi_cong');
    expect(repo.projectInputs.single.toJson()['progress'], 60);
  });

  test('sửa dự án đã hoàn thành: năm lấy từ ngày hoàn thành', () {
    final c = _edit(
      FakeContractorRepository(),
      status: 'hoan_thanh',
      finishedOn: '2024-06-30T00:00:00+07:00',
      existingPhotos: 3,
    );
    expect(c.year, 2024);
    expect(c.existingPhotos, 3);
  });

  test('ảnh: tối đa 20, quá thì cắt bớt và báo', () {
    final c = _edit(FakeContractorRepository(), existingPhotos: 18);
    expect(c.addPhotos(_photos(3)), 'Chỉ thêm được 2 ảnh nữa (tối đa 20).');
    expect(c.photos.length, 2);
    expect(c.canAddPhotos, isFalse);
    expect(c.addPhotos(_photos(1)), 'Dự án tối đa 20 ảnh.');
    c.removePhoto(0);
    expect(c.room, 1);
  });

  test('lưu lỗi thì hiện câu báo của máy chủ, mở khoá nút', () async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Tên dự án đã có.');
    final c = _create(repo);
    _fill(c);
    expect(await c.save(), isNull);
    expect(c.error, 'Tên dự án đã có.');
    expect(c.isBusy, isFalse);
  });

  test('tải ảnh lỗi vẫn trả dự án đã lưu, kèm câu báo thêm ảnh lại', () async {
    final repo = _FailUpload();
    final c = _create(repo);
    _fill(c);
    c.addPhotos(_photos(1));
    final result = await c.save();
    expect(result?.project.id, 5);
    expect(
      result?.message,
      'Đã lưu dự án nhưng chưa tải được ảnh: Ảnh quá lớn. '
      'Mở dự án để thêm ảnh lại.',
    );
  });

  test('đang gửi thì khoá, bấm lại không gửi thêm', () async {
    final gate = Completer<void>();
    final repo = FakeContractorRepository()..gate = gate.future;
    final c = _create(repo);
    _fill(c);
    final first = c.save();
    expect(c.busy, NtFormBusy.saving);
    expect(await c.save(), isNull);
    gate.complete();
    await first;
    expect(repo.calls.where((x) => x.startsWith('create')).length, 1);
  });
}

class _FailUpload extends FakeContractorRepository {
  @override
  Future<NtUploadResult> addProjectPhotos(projectId, files) async {
    throw const ApiException('Ảnh quá lớn.');
  }
}
