import 'dart:async';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/features/contractor/contractor_explore_controller.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_contractor_repository.dart';

/// Ghi lại toạ độ gửi kèm khi tải tin.
class _CoordsRepository extends FakeContractorRepository {
  final List<double?> lats = [];

  @override
  Future<List<NtExploreItem>> explore({
    String query = '',
    String filter = 'all',
    double? lat,
    double? lng,
    bool public = false,
  }) {
    lats.add(lat);
    return super.explore(query: query, filter: filter, lat: lat, lng: lng);
  }
}

/// GPS đã cho phép nhưng 5 giây mới có toạ độ.
class _SlowLocation implements LocationService {
  @override
  Future<LocationResult> current() async =>
      const LocationResult.ok(DevicePosition(lat: 1, lng: 2, accuracy: 5));

  @override
  Future<DevicePosition?> currentIfGranted() => Future.delayed(
    const Duration(seconds: 5),
    () => const DevicePosition(lat: 16, lng: 108, accuracy: 5),
  );

  @override
  Future<LocationProblem?> status() async => null;

  @override
  Future<void> openSettings() async {}
}

void main() {
  testWidgets(
    'GPS chậm: tải tin ngay không toạ độ, có GPS thì tải lại kèm toạ độ',
    (tester) async {
      final repo = _CoordsRepository();
      final controller = ContractorExploreController(repo, _SlowLocation());
      addTearDown(controller.dispose);
      unawaited(controller.load());
      await tester.pump(const Duration(seconds: 2));
      expect(repo.lats, [null]);
      expect(controller.hasLoaded, isTrue);
      await tester.pump(const Duration(seconds: 4));
      expect(repo.lats, [null, 16]);
      expect(controller.position?.lat, 16);
    },
  );
}
