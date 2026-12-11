import 'dart:convert';

import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Chủ nhà nhận báo cáo của một hồ sơ CTV (tên, SĐT Zalo); chỉ lưu trên máy này.
abstract interface class DossierOwnerStore {
  Future<OwnerContact> read(int dossierId);

  /// false khi kho khoá của máy lỗi (vẫn gửi được, lần sau nhập lại).
  Future<bool> write(int dossierId, OwnerContact owner);
}

class DeviceDossierOwnerStore implements DossierOwnerStore {
  const DeviceDossierOwnerStore();

  static const FlutterSecureStorage _secure = FlutterSecureStorage();

  /// Cùng khoá với app Vua Thầu cũ: cập nhật app vẫn giữ chủ nhà đã lưu.
  static String _key(int dossierId) => 'owner_$dossierId';

  @override
  Future<OwnerContact> read(int dossierId) async {
    try {
      final raw = await _secure.read(key: _key(dossierId));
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
    } on MissingPluginException {
      return OwnerContact.empty; // máy không có kho khoá: coi như chưa lưu
    }
    return OwnerContact.empty;
  }

  @override
  Future<bool> write(int dossierId, OwnerContact owner) async {
    try {
      await _secure.write(
        key: _key(dossierId),
        value: jsonEncode({'name': owner.name, 'phone': owner.phone}),
      );
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
