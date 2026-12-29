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
}
