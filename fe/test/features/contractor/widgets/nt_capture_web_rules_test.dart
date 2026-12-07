import 'package:buildmap/features/contractor/widgets/nt_capture_web_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('ntShouldCloseCamera', () {
    test('app máy: đóng khi inactive như cũ', () {
      expect(
        ntShouldCloseCamera(AppLifecycleState.inactive, isWeb: false),
        isTrue,
      );
      expect(
        ntShouldCloseCamera(AppLifecycleState.resumed, isWeb: false),
        isFalse,
      );
    });

    test('web: hộp hỏi quyền (inactive) không đóng, trang ẩn mới đóng', () {
      expect(
        ntShouldCloseCamera(AppLifecycleState.inactive, isWeb: true),
        isFalse,
      );
      expect(
        ntShouldCloseCamera(AppLifecycleState.resumed, isWeb: true),
        isFalse,
      );
      expect(
        ntShouldCloseCamera(AppLifecycleState.hidden, isWeb: true),
        isTrue,
      );
      expect(
        ntShouldCloseCamera(AppLifecycleState.paused, isWeb: true),
        isTrue,
      );
    });
  });

  group('ntVideoName', () {
    test('giữ tên có đuôi', () {
      expect(ntVideoName('REC_1.mp4', 'video/webm', 2), 'REC_1.mp4');
    });

    test('tên không đuôi lấy đuôi theo kiểu video', () {
      expect(ntVideoName('123', 'video/mp4', 1), 'video-1.mp4');
      expect(
        ntVideoName('123', 'video/webm;codecs="vp9,opus"', 2),
        'video-2.webm',
      );
      expect(ntVideoName('123', 'video/quicktime', 3), 'video-3.mov');
    });

    test('không rõ kiểu thì mặc định mp4', () {
      expect(ntVideoName('123', null, 4), 'video-4.mp4');
      expect(ntVideoName('123', 'application/octet-stream', 5), 'video-5.mp4');
    });
  });
}
