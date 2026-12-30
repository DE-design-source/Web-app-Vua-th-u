import 'dart:typed_data';
import 'dart:ui';

export 'photo_share_io.dart'
    if (dart.library.js_interop) 'photo_share_web.dart';

/// Bảng chia sẻ ảnh của máy. `DevicePhotoShare`: lưu ảnh vào máy trên web (iPhone có "Lưu hình ảnh"),
/// vì trình duyệt không cho trang web tự ghi vào thư viện ảnh. `SystemPhotoShare`: nút "Chia sẻ" trên mọi nền tảng.
abstract interface class PhotoShare {
  /// false khi trình duyệt không chia sẻ được tệp; `DevicePhotoShare` trên app cũng false (đã tự lưu ảnh).
  bool get isSupported;

  /// Gọi ngay trong lúc bấm nút (trình duyệt chỉ cho mở bảng chia sẻ từ cú bấm).
  /// Trả câu báo khi không mở được; rỗng khi đã mở (kể cả người dùng đóng lại).
  /// [origin]: vùng của nút bấm trên màn hình, iPad cần để neo bảng chia sẻ.
  Future<String> share(
    List<({String name, Uint8List bytes})> photos, {
    Rect? origin,
  });
}
