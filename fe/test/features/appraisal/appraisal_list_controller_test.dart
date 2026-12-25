import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/appraisal/appraisal_list_controller.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_appraisal_repository.dart';

void main() {
  test('tải trang đầu rồi Tải thêm tới hết', () async {
    final repo = FakeAppraisalRepository(total: 5, pageSize: 2);
    final controller = AppraisalListController(repo);
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.items.map((p) => p.id), [1, 2]);
    expect(controller.found, 5);
    expect(controller.hasMore, isTrue);

    await controller.loadMore();
    await controller.loadMore();
    expect(controller.items.map((p) => p.id), [1, 2, 3, 4, 5]);
    expect(controller.hasMore, isFalse);
    expect(repo.listCalls, [('', 1), ('', 2), ('', 3)]);

    await controller.loadMore();
    expect(repo.listCalls, hasLength(3));
  });

  test('tìm: gửi chữ đã cắt khoảng trắng, về trang 1', () async {
    final repo = FakeAppraisalRepository(total: 12);
    final controller = AppraisalListController(repo);
    addTearDown(controller.dispose);
    await controller.load();

    await controller.search('  1 ');
    expect(controller.query, '1');
    expect(controller.isSearching, isTrue);
    expect(controller.items.map((p) => p.id), [1, 10, 11, 12]);
    expect(repo.listCalls.last, ('1', 1));

    await controller.search('999');
    expect(controller.items, isEmpty);
    expect(controller.loading, isFalse);
    expect(controller.error, isEmpty);
  });

  test('lỗi khi tải: báo lỗi, tải lại được', () async {
    final repo = FakeAppraisalRepository()
      ..nextError = const ApiException('Bạn không có quyền.', status: 403);
    final controller = AppraisalListController(repo);
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.items, isEmpty);
    expect(controller.error, 'Bạn không có quyền.');
    expect(controller.loading, isFalse);

    await controller.load();
    expect(controller.error, isEmpty);
    expect(controller.items, hasLength(3));
  });

  test('tải thêm lỗi: giữ công trình đã có, thử lại được', () async {
    final repo = FakeAppraisalRepository(total: 3, pageSize: 2);
    final controller = AppraisalListController(repo);
    addTearDown(controller.dispose);
    await controller.load();

    repo.nextError = const ApiException.network();
    await controller.loadMore();
    expect(controller.items, hasLength(2));
    expect(controller.error, isNotEmpty);
    expect(controller.loadingMore, isFalse);

    await controller.loadMore();
    expect(controller.items.map((p) => p.id), [1, 2, 3]);
    expect(controller.error, isEmpty);
  });

  test('vừa lưu phiếu: gắn nhãn Đã chấm cho đúng công trình', () async {
    final controller = AppraisalListController(FakeAppraisalRepository());
    addTearDown(controller.dispose);
    await controller.load();
    var notified = 0;
    controller.addListener(() => notified++);

    controller.markAppraised(2);
    expect(controller.items.map((p) => p.isAppraised), [false, true, false]);
    expect(notified, 1);

    controller
      ..markAppraised(2)
      ..markAppraised(99);
    expect(notified, 1);
  });

  test('lọc Chưa chấm: lưu phiếu thì bỏ khỏi danh sách', () async {
    final repo = FakeAppraisalRepository(total: 3)..scored = {1};
    final controller = AppraisalListController(repo);
    addTearDown(controller.dispose);
    await controller.load();
    await controller.setFilter(AppraisalScoreFilter.todo);
    expect(controller.items.map((p) => p.id), [2, 3]);
    expect(repo.filterCalls.last, AppraisalScoreFilter.todo);
    controller.markAppraised(2);
    expect(controller.items.map((p) => p.id), [3]);
    expect(controller.found, 1);
  });
}
