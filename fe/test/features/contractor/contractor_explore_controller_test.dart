import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_explore_controller.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

/// Ghi lại toạ độ gửi kèm khi tải tin.
class _CoordsRepository extends FakeContractorRepository {
  final List<(double?, double?)> coords = [];

  @override
  Future<List<NtExploreItem>> explore({
    String query = '',
    String filter = 'all',
    double? lat,
    double? lng,
    bool public = false,
  }) {
    coords.add((lat, lng));
    return super.explore(
      query: query,
      filter: filter,
      lat: lat,
      lng: lng,
      public: public,
    );
  }
}

/// Đếm số lần hỏi quyền ([current]) và lấy vị trí im lặng.
class _CountingLocation implements LocationService {
  _CountingLocation({required this.granted});

  bool granted;
  int asked = 0;
  int silent = 0;

  static const _here = DevicePosition(lat: 16.05, lng: 108.2, accuracy: 6);

  @override
  Future<LocationResult> current() async {
    asked++;
    granted = true;
    return const LocationResult.ok(_here);
  }

  @override
  Future<DevicePosition?> currentIfGranted() async {
    silent++;
    return granted ? _here : null;
  }

  @override
  Future<LocationProblem?> status() async => null;

  @override
  Future<void> openSettings() async {}
}

void main() {
  late _CoordsRepository repo;

  setUp(() => repo = _CoordsRepository());

  ContractorExploreController make([
    LocationService location = const FakeLocationService(),
  ]) {
    final c = ContractorExploreController(
      repo,
      location,
      debounce: Duration.zero,
    );
    addTearDown(c.dispose);
    return c;
  }

  test('Tất cả: đã cho phép vị trí thì gửi toạ độ, không hỏi quyền', () async {
    final location = _CountingLocation(granted: true);
    final c = make(location);

    await c.load();

    expect(repo.calls, ['explore all']);
    expect(repo.coords, [(16.05, 108.2)]);
    expect(c.items, hasLength(1));
    expect(location.asked, 0);
    expect(c.isFiltered, isFalse);
  });

  test(
    'Tất cả: chưa cho phép vị trí thì tải không toạ độ, không hỏi quyền',
    () async {
      final location = _CountingLocation(granted: false);
      final c = make(location);

      await c.load();
      c.setFilter('verified');
      await pumpEventQueue();

      expect(repo.calls, ['explore all', 'explore verified']);
      expect(repo.coords, [(null, null), (null, null)]);
      expect(location.asked, 0);
      expect(c.position, isNull);
    },
  );

  test(
    'Gần tôi khi chưa cho phép thì hỏi quyền, lần sau dùng lại vị trí',
    () async {
      final location = _CountingLocation(granted: false);
      final c = make(location);

      await c.load();
      c.setFilter('near');
      await pumpEventQueue();
      c.setFilter('all');
      await pumpEventQueue();

      expect(location.asked, 1);
      expect(repo.coords, [(null, null), (16.05, 108.2), (16.05, 108.2)]);
    },
  );

  test('Gần tôi lấy vị trí rồi tải', () async {
    final c = make();

    c.setFilter('near');
    await pumpEventQueue();

    expect(repo.calls, ['explore near']);
    expect(c.position?.lat, 16.05);
    expect(c.isFiltered, isTrue);
  });

  test('Gần tôi khi chặn vị trí thì báo lỗi', () async {
    final c = make(
      const FakeLocationService(LocationResult.failed(LocationProblem.denied)),
    );

    c.setFilter('near');
    await pumpEventQueue();

    expect(repo.calls, isEmpty);
    expect(c.error, 'Bật quyền vị trí để xem nhà thầu gần bạn.');
  });

  test(
    'đổi sang Gần tôi mà chặn vị trí: bỏ tin chưa lọc, chỉ còn câu lỗi',
    () async {
      final c = make(
        const FakeLocationService(
          LocationResult.failed(LocationProblem.denied),
          false,
        ),
      );
      await c.load();
      expect(c.items, isNotEmpty);

      c.setFilter('near');
      await pumpEventQueue();

      expect(c.items, isEmpty);
      expect(c.error, 'Bật quyền vị trí để xem nhà thầu gần bạn.');
    },
  );

  test('gõ tìm thì chờ rồi tải theo từ khoá', () async {
    final c = make();

    c.search('Hùng');
    await Future<void>.delayed(Duration.zero);
    await pumpEventQueue();

    expect(repo.calls, ['explore all Hùng']);
    expect(c.isFiltered, isTrue);
  });

  test('bấm tìm tải ngay, lỗi thì giữ câu báo', () async {
    final c = make();
    repo.nextError = const ApiException('Mất mạng');

    await c.submit('nhà phố');

    expect(c.error, 'Mất mạng');
    expect(c.hasLoaded, isTrue);
    expect(c.isLoading, isFalse);
  });

  test('mở Bản đồ tải dự án một lần, chỉ hiện dự án có toạ độ', () async {
    final c = make();
    repo.projectsData = [
      NtProject.fromJson(ntProjectJson()),
      NtProject.fromJson({...ntProjectJson(), 'id': 8, 'lat': null}),
    ];

    c.setMap(true);
    await pumpEventQueue();
    c.setMap(false);
    c.setMap(true);
    await pumpEventQueue();

    expect(repo.calls, ['projects']);
    expect(c.showMap, isTrue);
    expect(c.mapLoaded, isTrue);
    expect(c.located, hasLength(1));
  });

  test('tải bản đồ lỗi thì giữ câu báo', () async {
    final c = make();
    repo.nextError = const ApiException('Mất mạng');

    c.setMap(true);
    await pumpEventQueue();

    expect(c.mapError, 'Mất mạng');
    expect(c.mapLoaded, isFalse);
    expect(c.mapLoading, isFalse);
  });

  test(
    'tải lại: chưa mở bản đồ thì chỉ tải tin, đã mở thì tải cả hai',
    () async {
      final c = make();

      await c.refresh();
      expect(repo.calls, ['explore all']);

      c.setMap(true);
      await pumpEventQueue();
      repo.calls.clear();
      await c.refresh();

      expect(repo.calls, unorderedEquals(['explore all', 'projects']));
    },
  );
}
