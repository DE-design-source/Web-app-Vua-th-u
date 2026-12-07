import 'dart:async';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_pin_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../../support/fakes.dart';
import 'fake_contractor_repository.dart';

void main() {
  test('có vị trí cũ thì đọc địa chỉ, không tìm', () async {
    final repo = FakeContractorRepository();
    final c = ContractorPinController(
      repo,
      const FakeLocationService(),
      initial: const LatLng(16, 108),
    );
    addTearDown(c.dispose);
    expect(c.hasStart, isTrue);
    expect(await c.start('Đà Nẵng'), isNull);
    expect(repo.calls, ['geocode']);
    expect(c.address, '12 Lê Lợi, Hải Châu, Đà Nẵng');
  });

  test('chưa có vị trí thì tìm theo địa chỉ đang nhập', () async {
    final repo = FakeContractorRepository();
    final c = ContractorPinController(repo, const FakeLocationService());
    addTearDown(c.dispose);
    expect(c.center, ContractorPinController.defaultCenter);
    final found = await c.start('Phường Hải Châu, Đà Nẵng');
    expect(found, const LatLng(16.06, 108.22));
    expect(c.center, found);
    expect(repo.calls.first, 'searchPlace Phường Hải Châu, Đà Nẵng');
  });

  test('không có địa chỉ thì không tìm; tìm không ra trả null', () async {
    final repo = FakeContractorRepository()..placeData = null;
    final c = ContractorPinController(repo, const FakeLocationService());
    addTearDown(c.dispose);
    expect(await c.start('  '), isNull);
    expect(repo.calls, isEmpty);
    expect(await c.search('xyz'), (point: null, stale: false));
    repo.nextError = const ApiException('Mất mạng');
    expect(await c.search('xyz'), (point: null, stale: false));
  });

  test('đọc địa chỉ lỗi thì để trống', () async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Mất mạng');
    final c = ContractorPinController(repo, const FakeLocationService());
    addTearDown(c.dispose);
    await c.reverse();
    expect(c.address, '');
  });

  testWidgets('kéo bản đồ: đọc địa chỉ một lần sau khi dừng tay', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    final c = ContractorPinController(repo, const FakeLocationService());
    addTearDown(c.dispose);
    c.moved(const LatLng(16, 108), byUser: true);
    await tester.pump(const Duration(milliseconds: 300));
    c.moved(const LatLng(16.1, 108.1), byUser: true);
    c.moved(const LatLng(16.2, 108.2), byUser: false);
    await tester.pump(const Duration(milliseconds: 700));
    expect(repo.calls, ['geocode']);
    expect(c.center, const LatLng(16.2, 108.2));
  });

  test('vị trí của tôi: lấy được thì dời tâm', () async {
    final repo = FakeContractorRepository();
    final c = ContractorPinController(repo, const FakeLocationService());
    addTearDown(c.dispose);
    final r = await c.locate();
    expect(r.point, const LatLng(16.05, 108.2));
    expect(r.message, '');
    expect(c.locating, isFalse);
  });

  test('vị trí bị từ chối hoặc lỗi thì báo kéo bản đồ ghim tay', () async {
    final repo = FakeContractorRepository();
    final denied = ContractorPinController(
      repo,
      const FakeLocationService(
        LocationResult.failed(LocationProblem.deniedForever),
      ),
    );
    addTearDown(denied.dispose);
    expect(
      (await denied.locate()).message,
      'Chưa cho phép vị trí. Kéo bản đồ để ghim tay.',
    );
    final off = ContractorPinController(
      repo,
      const FakeLocationService(
        LocationResult.failed(LocationProblem.unavailable),
      ),
    );
    addTearDown(off.dispose);
    expect(
      (await off.locate()).message,
      'Chưa lấy được vị trí. Kéo bản đồ để ghim tay.',
    );
  });

  test('tìm ban đầu chậm: đã lấy vị trí của tôi thì bỏ kết quả tìm', () async {
    final repo = _SlowSearchRepository();
    final c = ContractorPinController(repo, const FakeLocationService());
    addTearDown(c.dispose);
    final started = c.start('Đà Nẵng');
    final mine = await c.locate();
    repo.finish('Đà Nẵng', const NtPlace(name: 'X', lat: 10, lng: 106));
    expect(await started, isNull);
    expect(c.center, mine.point);
    expect(c.center, const LatLng(16.05, 108.2));
  });

  test(
    'tìm ban đầu chậm: người dùng đã kéo bản đồ thì giữ chỗ đã kéo',
    () async {
      final repo = _SlowSearchRepository();
      final c = ContractorPinController(repo, const FakeLocationService());
      addTearDown(c.dispose);
      final started = c.start('Đà Nẵng');
      c.moved(const LatLng(16.3, 108.3), byUser: true);
      repo.finish('Đà Nẵng', const NtPlace(name: 'X', lat: 10, lng: 106));
      expect(await started, isNull);
      expect(c.center, const LatLng(16.3, 108.3));
    },
  );

  test(
    'hai lần tìm chồng nhau: kết quả cũ về sau không đè kết quả mới',
    () async {
      final repo = _SlowSearchRepository();
      final c = ContractorPinController(repo, const FakeLocationService());
      addTearDown(c.dispose);
      final first = c.search('Huế');
      final second = c.search('Đà Nẵng');
      repo.finish('Đà Nẵng', const NtPlace(name: 'B', lat: 16.06, lng: 108.22));
      expect(await second, (point: const LatLng(16.06, 108.22), stale: false));
      repo.finish('Huế', const NtPlace(name: 'A', lat: 16.46, lng: 107.59));
      expect(await first, (point: null, stale: true));
      expect(c.center, const LatLng(16.06, 108.22));
    },
  );
}

/// Tìm địa chỉ chờ tới khi test gọi [finish] cho đúng câu tìm.
class _SlowSearchRepository extends FakeContractorRepository {
  final Map<String, Completer<NtPlace?>> _pending = {};

  void finish(String query, NtPlace? place) => _pending[query]?.complete(place);

  @override
  Future<NtPlace?> searchPlace(String query) {
    calls.add('searchPlace $query');
    return (_pending[query] = Completer<NtPlace?>()).future;
  }
}
