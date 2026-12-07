import 'dart:async';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_project_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

void main() {
  test('tải chi tiết: dự án, nhật ký mới nhất, link ảnh có cỡ', () async {
    final repo = FakeContractorRepository();
    final c = ContractorProjectController(repo, 5);
    addTearDown(c.dispose);

    await c.load();

    expect(repo.calls, ['project 5']);
    expect(c.detail?.project.name, 'Nhà phố Hải Châu');
    expect(c.latest?.id, 70);
    expect(c.photo(31).url, 'http://test/nt/photos/31?size=small');
    expect(c.photo(31, small: false).url, 'http://test/nt/photos/31');
    expect(c.loading, isFalse);
  });

  test('lỗi tải giữ câu báo', () async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Không thấy dự án');
    final c = ContractorProjectController(repo, 5);
    addTearDown(c.dispose);

    await c.load();

    expect(c.detail, isNull);
    expect(c.loadError, 'Không thấy dự án');
  });

  test('đánh dấu hoàn thành rồi tải lại', () async {
    final repo = FakeContractorRepository();
    final c = ContractorProjectController(repo, 5);
    addTearDown(c.dispose);
    await c.load();

    final message = await c.toggleStatus();

    expect(message, 'Đã lưu dự án.');
    expect(repo.calls, [
      'project 5',
      'updateProject 5 hoan_thanh',
      'project 5',
    ]);
    expect(repo.projectInputs.single.name, 'Nhà phố Hải Châu');
    expect(c.changed, isTrue);
  });

  test('dự án đã xong thì chuyển về đang thi công', () async {
    final repo = FakeContractorRepository()
      ..detailData = NtProjectDetail.fromJson(
        ntDetailJson(status: 'hoan_thanh'),
      );
    final c = ContractorProjectController(repo, 5);
    addTearDown(c.dispose);
    await c.load();

    await c.toggleStatus();

    expect(repo.projectInputs.single.status, NtStatus.dangThiCong);
  });

  test('xoá dự án không tải lại', () async {
    final repo = FakeContractorRepository();
    final c = ContractorProjectController(repo, 5);
    addTearDown(c.dispose);

    expect(await c.deleteProject(), 'Đã xoá dự án Nhà phố Hải Châu.');
    expect(repo.calls, ['deleteProject 5']);
  });

  test('xoá nhật ký rồi tải lại', () async {
    final repo = FakeContractorRepository();
    final c = ContractorProjectController(repo, 5);
    addTearDown(c.dispose);

    expect(await c.deleteLog(70), 'Đã xoá nhật ký.');
    expect(repo.calls, ['deleteLog 5 70', 'project 5']);
  });

  test('thao tác lỗi trả null, giữ câu báo, không tải lại', () async {
    final repo = FakeContractorRepository();
    final c = ContractorProjectController(repo, 5);
    addTearDown(c.dispose);
    repo.nextError = const ApiException('Mất mạng');

    expect(await c.deleteLog(70), isNull);
    expect(c.error, 'Mất mạng');
    expect(c.changed, isFalse);
    expect(repo.calls, ['deleteLog 5 70']);
  });

  test('đang gửi thì bỏ qua lần bấm thứ hai', () async {
    final repo = FakeContractorRepository();
    final gate = Completer<void>();
    repo.gate = gate.future;
    final c = ContractorProjectController(repo, 5);
    addTearDown(c.dispose);

    final first = c.deleteProject();
    expect(c.busy, isTrue);
    expect(await c.deleteProject(), isNull);
    gate.complete();
    await first;

    expect(repo.calls, ['deleteProject 5']);
    expect(c.busy, isFalse);
  });

  test(
    'kéo tải lại về chậm sau khi đổi trạng thái thì không đè dữ liệu mới',
    () async {
      final repo = _SlowProjectRepository();
      final c = ContractorProjectController(repo, 5);
      addTearDown(c.dispose);
      final first = c.load();
      repo.finish(0, NtProjectDetail.fromJson(ntDetailJson()));
      await first;
      expect(c.detail?.project.status, NtStatus.dangThiCong);

      final pull = c.load();
      final saved = c.toggleStatus();
      await Future<void>.delayed(Duration.zero);
      repo.finish(
        2,
        NtProjectDetail.fromJson(ntDetailJson(status: 'hoan_thanh')),
      );
      expect(await saved, 'Đã lưu dự án.');
      expect(c.detail?.project.status, NtStatus.hoanThanh);
      repo.finish(1, NtProjectDetail.fromJson(ntDetailJson()));
      await pull;
      expect(c.detail?.project.status, NtStatus.hoanThanh);
      expect(c.loading, isFalse);
    },
  );
}

/// Tải chi tiết chờ tới khi test gọi [finish] cho đúng lần gọi (đếm từ 0).
class _SlowProjectRepository extends FakeContractorRepository {
  final List<Completer<NtProjectDetail>> _pending = [];

  void finish(int index, NtProjectDetail data) =>
      _pending[index].complete(data);

  @override
  Future<NtProjectDetail> project(int id) {
    calls.add('project $id');
    final done = Completer<NtProjectDetail>();
    _pending.add(done);
    return done.future;
  }
}
