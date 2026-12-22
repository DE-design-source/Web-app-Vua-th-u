import 'dart:typed_data';

/// App Android, iOS: lưu ảnh bằng thư viện ảnh của máy, không tải tệp.
bool get canAutoDownload => false;

Future<void> downloadImage(Uint8List bytes, String name) async {}
