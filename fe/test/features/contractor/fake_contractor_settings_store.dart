import 'package:buildmap/core/storage/contractor_settings_store.dart';

/// Cài đặt nhà thầu giữ trong bộ nhớ.
class FakeContractorSettingsStore implements ContractorSettingsStore {
  bool grid = false;
  bool saveToDevice = false;
  final Map<int, OwnerContact> owners = {};

  @override
  Future<bool> readCameraGrid() async => grid;

  @override
  Future<void> writeCameraGrid(bool on) async => grid = on;

  @override
  Future<bool> readSaveToDevice() async => saveToDevice;

  @override
  Future<void> writeSaveToDevice(bool on) async => saveToDevice = on;

  @override
  Future<OwnerContact> readOwner(int projectId) async =>
      owners[projectId] ?? OwnerContact.empty;

  @override
  Future<bool> writeOwner(int projectId, OwnerContact owner) async {
    owners[projectId] = owner;
    return true;
  }
}
