import 'dart:typed_data';

export 'photo_share_io.dart'
    if (dart.library.js_interop) 'photo_share_web.dart';

/// Lưu ảnh vào máy trên web: mở bảng chia sẻ của máy (iPhone có "Lưu hình ảnh"),
/// vì trình duyệt không cho trang web tự ghi vào thư viện ảnh.
abstract interface class PhotoShare {
  /// false trên app (đã tự lưu vào thư viện ảnh) và trên trình duyệt không chia sẻ được tệp.
  bool get isSupported;

  /// Gọi ngay trong lúc bấm nút (trình duyệt chỉ cho mở bảng chia sẻ từ cú bấm).
  /// Trả câu báo khi không mở được; rỗng khi đã mở (kể cả người dùng đóng lại).
  Future<String> share(List<({String name, Uint8List bytes})> photos);
}
