import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Chủ nhà nhận báo cáo của một dự án (chỉ lưu trên máy này).
class OwnerContact {
  const OwnerContact({required this.name, required this.phone});

  static const OwnerContact empty = OwnerContact(name: '', phone: '');

  final String name;
  final String phone;
}

/// Cài đặt riêng của nhà thầu trên máy: lưới camera, lưu ảnh vào máy, chủ nhà theo dự án.
abstract interface class ContractorSettingsStore {
  Future<bool> readCameraGrid();
  Future<void> writeCameraGrid(bool on);

  /// "Lưu ảnh vào máy": ảnh nhật ký lưu vào thư viện ảnh ngay khi chụp. Mặc định bật.
  Future<bool> readSaveToDevice();
  Future<void> writeSaveToDevice(bool on);
  Future<OwnerContact> readOwner(int projectId);

  /// false khi kho khoá của máy lỗi (lần sau nhập lại).
  Future<bool> writeOwner(int projectId, OwnerContact owner);
}

class DeviceContractorSettingsStore implements ContractorSettingsStore {
  const DeviceContractorSettingsStore();

  static const FlutterSecureStorage _secure = FlutterSecureStorage();
  static const String _gridKey = 'nt_camera_grid';
  static const String _saveKey = 'nt_save_device';

  static String _ownerKey(int projectId) => 'nt_owner_$projectId';

  @override
  Future<bool> readCameraGrid() async =>
      (await SharedPreferences.getInstance()).getBool(_gridKey) ?? true;

  @override
  Future<void> writeCameraGrid(bool on) async =>
      (await SharedPreferences.getInstance()).setBool(_gridKey, on);

  @override
  Future<bool> readSaveToDevice() async =>
      (await SharedPreferences.getInstance()).getBool(_saveKey) ?? true;

  @override
  Future<void> writeSaveToDevice(bool on) async =>
      (await SharedPreferences.getInstance()).setBool(_saveKey, on);

  @override
  Future<OwnerContact> readOwner(int projectId) async {
    try {
      final raw = await _secure.read(key: _ownerKey(projectId));
      final json = raw == null ? null : jsonDecode(raw);
      if (json is Map<String, dynamic>) {
        final name = json['name'];
        final phone = json['phone'];
        return OwnerContact(
          name: name is String ? name : '',
          phone: phone is String ? phone : '',
        );
      }
    } on FormatException {
      return OwnerContact.empty;
    } on PlatformException {
      return OwnerContact.empty;
    }
    return OwnerContact.empty;
  }

  @override
  Future<bool> writeOwner(int projectId, OwnerContact owner) async {
    try {
      await _secure.write(
        key: _ownerKey(projectId),
        value: jsonEncode({'name': owner.name, 'phone': owner.phone}),
      );
      return true;
    } on PlatformException {
      return false;
    }
  }
}
