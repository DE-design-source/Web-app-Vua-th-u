import 'dart:typed_data';

import 'package:buildmap/core/storage/photo_share.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('app: không cần bảng chia sẻ (ảnh đã tự lưu vào máy)', () async {
    const share = DevicePhotoShare();
    expect(share.isSupported, isFalse);
    expect(await share.share([(name: 'a.jpg', bytes: Uint8List(1))]), '');
  });
}
