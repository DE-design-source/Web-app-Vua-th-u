import 'package:flutter/foundation.dart';

/// Bấm Xong ở màn chụp: từ lúc bấm (đăng nhập, điền địa chỉ) tới khi tải xong [busy] bật,
/// để không bấm Xong lần nữa (gửi trùng) hay chụp thêm (ảnh bị ghi đè).
mixin CaptureSubmit on ChangeNotifier {
  bool get uploading;
  bool get hasMedia;
  bool get closed;
  Future<bool> upload();

  bool _submitting = false;

  /// Đã bấm Xong mà chưa xong: khoá Xong, nút chụp, chọn ảnh, bỏ ảnh.
  bool get busy => uploading || _submitting;

  /// [prepare]: việc trước khi tải (khách đăng nhập, điền địa chỉ); false là dừng, ảnh vẫn giữ.
  Future<bool> submit([Future<bool> Function()? prepare]) async {
    if (busy || !hasMedia) return false;
    _submitting = true;
    _notifySubmit();
    try {
      if (prepare != null && !await prepare()) return false;
      return await upload();
    } finally {
      _submitting = false;
      _notifySubmit();
    }
  }

  void _notifySubmit() {
    if (!closed) notifyListeners();
  }
}
