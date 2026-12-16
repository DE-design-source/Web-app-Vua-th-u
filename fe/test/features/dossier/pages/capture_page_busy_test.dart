import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_dossier_repository.dart';

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets(
    'khách bấm Xong: trong lúc đăng nhập nút Xong bị khoá, không hỏi lại',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = FakeDossierRepository();
      final controller = CaptureController(
        repository: repository,
        location: const FakeLocationService(),
        maxPhotos: 20,
        minPhotos: 5,
        maxVideos: 5,
      );
      final signIn = Completer<bool>();
      var asked = 0;
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          theme: AppTheme.light,
          home: const SizedBox.shrink(),
        ),
      );
      unawaited(
        navigator.currentState?.push(
          MaterialPageRoute<Object?>(
            builder: (_) => CapturePage(
              controller: controller,
              listCameras: () async => [],
              ensureSignedIn: (_) {
                asked++;
                return signIn.future;
              },
            ),
          ),
        ),
      );
      await _frames(tester);
      controller.addPicked([
        ShotModel(name: 'a.jpg', bytes: Uint8List.fromList([1])),
      ]);
      await _frames(tester);

      await tester.tap(find.textContaining('Xong ·'));
      await _frames(tester);
      expect(asked, 1);
      expect(controller.busy, isTrue);

      await tester.tap(find.textContaining('Xong ·'), warnIfMissed: false);
      await _frames(tester);
      expect(asked, 1);

      signIn.complete(true);
      await _frames(tester);
      expect(
        repository.calls.where((c) => c.startsWith('create')),
        hasLength(1),
      );
    },
  );
}
