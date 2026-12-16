import 'dart:async';

import 'package:buildmap/core/device/camera_stream.dart';
import 'package:camera/camera.dart';

export 'package:buildmap/core/device/camera_stream.dart';

List<CameraDescription>? _cameras;

/// Danh sách máy ảnh, lấy 1 lần cho cả phiên. Trên web, mỗi lần lấy plugin mở lần lượt từng máy ảnh của điện thoại
/// để biết cái nào là camera sau: mở trang chụp rất chậm, Safari còn có thể hỏi quyền lại (góp ý 16/12/2026).
Future<List<CameraDescription>> cachedCameras() async {
  final hit = _cameras;
  if (hit != null && hit.isNotEmpty) return hit;
  return _cameras = await availableCameras();
}

/// Bỏ danh sách đã nhớ (mở máy ảnh lỗi: có thể máy ảnh đã đổi), lần sau lấy lại.
void forgetCameras() => _cameras = null;

/// Web: dò khung ngắm mỗi [watchEvery]; luồng máy ảnh bị ngắt (khung ngắm đen) thì tự mở lại,
/// không phải thoát ra vào lại (góp ý 16/12/2026).
mixin CaptureWatch {
  static const watchEvery = Duration(seconds: 2);

  /// Tắt hình liền bao nhiêu lần dò thì mở lại máy ảnh.
  static const mutedLimit = 3;

  /// Có dò không (mặc định chỉ trên web).
  bool get watch;

  /// Đọc tình trạng luồng hình (thử thì thay bằng hàm giả).
  CameraStream Function() get streamState;

  /// Đang mở, không chụp / quay / mở dở: dò được.
  bool get canReopen;
  Future<void> close();
  Future<void> open();

  Timer? _watcher;
  int _muted = 0;

  void startWatch() {
    _watcher?.cancel();
    _muted = 0;
    if (!watch) return;
    _watcher = Timer.periodic(watchEvery, (_) => checkStream());
  }

  void stopWatch() {
    _watcher?.cancel();
    _watcher = null;
  }

  /// Dò 1 lần (bộ hẹn giờ gọi): luồng đã ngắt, hoặc tắt hình [mutedLimit] lần liền, thì mở lại máy ảnh.
  /// Đang chụp, quay, mở dở thì để lần sau.
  void checkStream() {
    if (!canReopen) return;
    final s = streamState();
    _muted = s == CameraStream.muted ? _muted + 1 : 0;
    if (s != CameraStream.dead && _muted < mutedLimit) return;
    _muted = 0;
    unawaited(_reopen());
  }

  Future<void> _reopen() async {
    await close();
    await open();
  }
}
