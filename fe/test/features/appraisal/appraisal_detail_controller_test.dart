import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/appraisal/appraisal_detail_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_appraisal_repository.dart';

Future<AppraisalDetailController> _loaded(FakeAppraisalRepository repo) async {
  final controller = AppraisalDetailController(repo, 12);
  addTearDown(controller.dispose);
  await controller.load();
  return controller;
}

void main() {
  test('tải công trình và phiếu đã lưu', () async {
    final repo = FakeAppraisalRepository()
      ..sheet = appraisalJson(
        scores: {'ve_sinh': 3},
        note: 'Gọn',
        updatedAt: '2026-12-15T08:00:00+07:00',
      );
    final controller = await _loaded(repo);

    expect(controller.loading, isFalse);
    expect(controller.project?.photos, hasLength(2));
    expect(controller.scores, {'ve_sinh': 3});
    expect(controller.note, 'Gọn');
    expect(controller.score, '3/4');
    expect(controller.isDirty, isFalse);
  });

  test('bấm sao: chọn, đổi, bấm lại sao đang chọn là bỏ chấm', () async {
    final controller = await _loaded(FakeAppraisalRepository());

    controller.rate('ve_sinh', 2);
    expect(controller.scores, {'ve_sinh': 2});
    expect(controller.isDirty, isTrue);

    controller.rate('ve_sinh', 4);
    expect(controller.scores, {'ve_sinh': 4});

    controller.rate('ve_sinh', 4);
    expect(controller.scores, isEmpty);
    expect(controller.isDirty, isFalse);
  });

  test('lưu: gửi đủ tiêu chí (0 là bỏ chấm), báo câu của máy chủ', () async {
    final repo = FakeAppraisalRepository()
      ..sheet = appraisalJson(scores: {'an_toan': 2});
    final controller = await _loaded(repo);
    expect(controller.isSaved, isFalse);

    controller
      ..rate('ve_sinh', 3)
      ..rate('an_toan', 2)
      ..setNote('  Cần che chắn thêm  ');
    final message = await controller.save();

    expect(message, 'Đã lưu thẩm định.');
    expect(repo.saves.single.$1, {'ve_sinh': 3, 'be_tong': 0, 'an_toan': 0});
    expect(repo.saves.single.$2, 'Cần che chắn thêm');
    expect(controller.saved, isTrue);
    expect(controller.saving, isFalse);
    expect(controller.scores, {'ve_sinh': 3});
    expect(controller.appraisal?.isSaved, isTrue);
    expect(controller.isDirty, isFalse);
    expect(controller.isSaved, isTrue); // nút xanh lá "Đã lưu thẩm định"
    controller.rate('be_tong', 1);
    expect(controller.isSaved, isFalse); // sửa lại: về nút Lưu
  });

  test('không chấm và không ghi chú: báo lỗi, không gửi', () async {
    final repo = FakeAppraisalRepository();
    final controller = await _loaded(repo);

    controller.setNote('   ');
    expect(await controller.save(), isNull);
    expect(controller.error, contains('Chấm sao ít nhất 1 tiêu chí'));
    expect(repo.saves, isEmpty);

    controller.rate('be_tong', 1);
    expect(controller.error, isEmpty);
  });

  test('lưu lỗi: giữ điểm đang chấm, báo lỗi', () async {
    final repo = FakeAppraisalRepository();
    final controller = await _loaded(repo);
    controller.rate('be_tong', 2);

    repo.nextError = const ApiException.network();
    expect(await controller.save(), isNull);
    expect(controller.error, const ApiException.network().message);
    expect(controller.scores, {'be_tong': 2});
    expect(controller.saved, isFalse);
    expect(controller.saving, isFalse);
  });

  test('không thấy hồ sơ: notFound', () async {
    final repo = FakeAppraisalRepository()
      ..nextError = const ApiException('Không tìm thấy dự án.', status: 404);
    final controller = await _loaded(repo);

    expect(controller.notFound, isTrue);
    expect(controller.loadError, 'Không tìm thấy dự án.');
    expect(controller.appraisal, isNull);
  });

  test('lỗi mạng khi tải: báo lỗi, tải lại được', () async {
    final repo = FakeAppraisalRepository()
      ..nextError = const ApiException.network();
    final controller = await _loaded(repo);
    expect(controller.notFound, isFalse);
    expect(controller.loadError, isNotEmpty);

    await controller.load();
    expect(controller.loadError, isEmpty);
    expect(controller.appraisal, isNotNull);
  });
}
