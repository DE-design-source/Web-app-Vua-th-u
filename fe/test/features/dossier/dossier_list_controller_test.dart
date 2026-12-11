import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_list_controller.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/house_json.dart';
import 'fake_dossier_repository.dart';

/// Máy chủ có [total] hồ sơ, mỗi lần trả tối đa [page].
class _PagedRepository extends FakeDossierRepository {
  _PagedRepository({required this.total, required this.page});

  final int total;
  final int page;
  final List<int> offsets = [];

  @override
  Future<DossierHomeModel> home(String tab, {int offset = 0}) async {
    await super.home(tab, offset: offset);
    offsets.add(offset);
    final end = (offset + page).clamp(0, total);
    return DossierHomeModel.fromJson({
      ...homeJson(
        rows: [for (var i = offset; i < end; i++) dossierJson(id: i)],
      ),
      'has_more': end < total,
    });
  }
}

void main() {
  test('quá một trang: Tải thêm nối tiếp tới hết', () async {
    final repo = _PagedRepository(total: 5, page: 2);
    final controller = DossierListController(repo);
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.items.map((d) => d.id), [0, 1]);
    expect(controller.hasMore, isTrue);

    await controller.loadMore();
    await controller.loadMore();
    expect(controller.items.map((d) => d.id), [0, 1, 2, 3, 4]);
    expect(controller.hasMore, isFalse);
    expect(repo.offsets, [0, 2, 4]);

    await controller.loadMore();
    expect(repo.offsets, [0, 2, 4]);
  });

  test('máy chủ cũ không có has_more: không hiện Tải thêm', () async {
    final controller = DossierListController(FakeDossierRepository());
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.hasMore, isFalse);
  });

  test('tải thêm lỗi: giữ hồ sơ đã có, báo lỗi, thử lại được', () async {
    final repo = _PagedRepository(total: 3, page: 2);
    final controller = DossierListController(repo);
    addTearDown(controller.dispose);
    await controller.load();

    repo.nextError = const ApiException.network();
    await controller.loadMore();
    expect(controller.items, hasLength(2));
    expect(controller.error, isNotEmpty);
    expect(controller.loadingMore, isFalse);

    await controller.loadMore();
    expect(controller.items, hasLength(3));
  });

  test('đổi tab thì bỏ trạng thái trang cũ', () async {
    final repo = _PagedRepository(total: 5, page: 2);
    final controller = DossierListController(repo);
    addTearDown(controller.dispose);
    await controller.load();
    await controller.loadMore();

    await controller.selectTab('todo');
    expect(controller.items.map((d) => d.id), [0, 1]);
    expect(repo.offsets.last, 0);
  });
}
