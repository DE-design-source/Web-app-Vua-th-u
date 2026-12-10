import 'dart:typed_data';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mô tả nhật ký: hạng mục theo thứ tự cố định rồi ghi chú', () {
    expect(
      ntComposeNote({'Xây tô', 'Cốp pha'}, 'Tầng 2'),
      'Cốp pha, Xây tô. Tầng 2',
    );
    expect(ntComposeNote({'Đổ bê tông'}, '  '), 'Đổ bê tông');
    expect(ntComposeNote({}, ' Lắp cốp pha '), 'Lắp cốp pha');
    expect(ntComposeNote({}, ''), '');
  });

  test('giờ, vị trí nhật ký lấy theo ảnh đầu tiên', () {
    final meta = ntLogMeta(
      [
        NtShot(
          name: 'a.png',
          bytes: Uint8List(1),
          takenAt: DateTime.utc(2026, 12, 4, 10, 5),
          lat: 16.1,
          lng: 108.1,
          address: 'Hải Châu',
        ),
      ],
      const DevicePosition(lat: 1, lng: 2, accuracy: 5),
      'Khác',
    );
    expect(meta.toJson(), {
      't': '2026-12-04 17:05',
      'lat': 16.1,
      'lng': 108.1,
      'addr': 'Hải Châu',
    });
  });

  test('không có ảnh thì dùng vị trí hiện tại', () {
    final meta = ntLogMeta(
      const [],
      const DevicePosition(lat: 1, lng: 2, accuracy: 5),
      'Hải Châu',
    );
    expect((meta.lat, meta.lng, meta.address), (1.0, 2.0, 'Hải Châu'));
  });

  test('ảnh đầu chưa có địa chỉ: lấy địa chỉ của ảnh sau', () {
    NtShot shot(String address) => NtShot(
      name: 'a.png',
      bytes: Uint8List(1),
      takenAt: DateTime.utc(2026, 12, 4, 10, 5),
      lat: 16.1,
      lng: 108.1,
      address: address,
    );
    const here = DevicePosition(lat: 1, lng: 2, accuracy: 5);
    expect(
      ntLogMeta([shot(''), shot('Hải Châu')], here, 'Khác').address,
      'Hải Châu',
    );
    expect(ntLogMeta([shot('')], here, 'Khác').address, 'Khác');
  });
}
