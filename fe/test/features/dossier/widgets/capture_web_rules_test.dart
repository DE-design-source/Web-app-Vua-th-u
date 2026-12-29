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
}
