import 'package:camera/camera.dart';

/// Đèn flash của máy ảnh màn chụp: tắt → luôn bật → tự động.
mixin CaptureFlash {
  CameraController? get camera;
  void Function(String message) get onError;

  /// Báo màn hình vẽ lại (dùng chung với thu phóng).
  void notifyZoom();

  FlashMode flash = FlashMode.off;

  /// Mở máy ảnh xong: đặt lại đèn đang chọn; máy không có đèn thì về tắt.
  Future<void> applyFlash(CameraController c) async {
    try {
      await c.setFlashMode(flash);
    } on Exception {
      flash = FlashMode.off;
    }
  }

  Future<void> cycleFlash() async {
    final c = camera;
    if (c == null) return;
    final next = switch (flash) {
      FlashMode.off => FlashMode.always,
      FlashMode.always => FlashMode.auto,
      _ => FlashMode.off,
    };
    try {
      await c.setFlashMode(next);
      flash = next;
      notifyZoom();
    } on Exception {
      onError('Máy này không đổi được đèn flash.');
    }
  }
}
