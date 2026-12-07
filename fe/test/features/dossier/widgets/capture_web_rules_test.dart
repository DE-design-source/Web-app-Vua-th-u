import 'package:buildmap/features/dossier/widgets/capture_web_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('shouldCloseCamera', () {
    test('điện thoại: đóng khi inactive như cũ', () {
      expect(shouldCloseCamera(AppLifecycleState.inactive, isWeb: false), true);
      expect(shouldCloseCamera(AppLifecycleState.resumed, isWeb: false), false);
      expect(shouldCloseCamera(AppLifecycleState.hidden, isWeb: false), false);
    });

    test('web: hộp hỏi quyền (inactive) không đóng, trang ẩn mới đóng', () {
      expect(shouldCloseCamera(AppLifecycleState.inactive, isWeb: true), false);
      expect(shouldCloseCamera(AppLifecycleState.resumed, isWeb: true), false);
      expect(shouldCloseCamera(AppLifecycleState.hidden, isWeb: true), true);
      expect(shouldCloseCamera(AppLifecycleState.paused, isWeb: true), true);
    });
  });

  group('captureVideoName', () {
    test('giữ tên đã có đuôi', () {
      expect(captureVideoName('VID_1.mp4', 'video/mp4', 5), 'VID_1.mp4');
      expect(captureVideoName('clip.mov', null, 5), 'clip.mov');
    });

    test('tên web không đuôi: lấy đuôi theo kiểu video', () {
      expect(captureVideoName('1733', 'video/mp4', 7), 'video_7.mp4');
      expect(
        captureVideoName('1733', 'video/webm;codecs=vp8', 7),
        'video_7.webm',
      );
      expect(captureVideoName('1733', 'video/quicktime', 7), 'video_7.mov');
    });

    test('không rõ kiểu hoặc tên rỗng: mặc định mp4', () {
      expect(captureVideoName('1733', null, 7), 'video_7.mp4');
      expect(
        captureVideoName('', 'application/octet-stream', 7),
        'video_7.mp4',
      );
    });
  });
}
