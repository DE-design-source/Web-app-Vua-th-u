import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_shots.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

CaptureController _controller(
  FakeDossierRepository repository, {
  bool checkPhotos = true,
}) => CaptureController(
  repository: repository,
  location: const FakeLocationService(),
  maxPhotos: 20,
  minPhotos: 5,
  maxVideos: 5,
  checkPhotos: checkPhotos,
);

void _shoot(CaptureController c, int i) =>
    c.addShot('$i.jpg', Uint8List.fromList([i]), DateTime.utc(2026, 12, 13));

void main() {
  test('chụp xong thì AI kiểm từng ảnh, lần lượt, có lỗi thì nhắc', () async {
    final gate = Completer<void>();
    final repository = FakeDossierRepository()
      ..checkGate = gate.future
      ..checkProblems = ['Không có vị trí'];
    final c = _controller(repository);
    addTearDown(c.dispose);
    _shoot(c, 1);
    _shoot(c, 2);
    expect(c.checkingLabel, 'Ảnh 1 · AI đang kiểm tra…');
    expect(repository.calls, ['check 1.jpg']);
    gate.complete();
    await pumpEventQueue();
    expect(repository.calls, ['check 1.jpg', 'check 2.jpg']);
    expect(c.checkingLabel, isEmpty);
    expect(c.checkProblem, 'Ảnh 2: Không có vị trí');
    expect(c.hasProblem(c.shots.first), isTrue);
  });

  test('kiểm lỗi mạng thì bỏ qua, ảnh vẫn giữ; khách thì không kiểm', () async {
    final repository = FakeDossierRepository()
      ..nextError = const ApiException('Mất mạng');
    final c = _controller(repository);
    addTearDown(c.dispose);
    _shoot(c, 1);
    await pumpEventQueue();
    expect(c.checkingLabel, isEmpty);
    expect(c.checkProblem, isEmpty);
    expect(c.shots, hasLength(1));

    final guest = FakeDossierRepository();
    final g = _controller(guest, checkPhotos: false);
    addTearDown(g.dispose);
    _shoot(g, 1);
    await pumpEventQueue();
    expect(guest.calls, isEmpty);
  });

  test('bấm Xong khi còn ảnh chờ kiểm: thôi kiểm, tải lên luôn', () async {
    final gate = Completer<void>();
    final repository = FakeDossierRepository()..checkGate = gate.future;
    final c = _controller(repository);
    addTearDown(c.dispose);
    _shoot(c, 1);
    _shoot(c, 2);
    final done = c.upload();
    gate.complete();
    expect(await done, isTrue);
    await pumpEventQueue();
    expect(repository.calls, ['check 1.jpg', 'create 2']);
  });

  testWidgets('tấm ảnh đã chụp: bỏ được ảnh, chọn thêm từ máy', (tester) async {
    final c = _controller(FakeDossierRepository(), checkPhotos: false);
    addTearDown(c.dispose);
    _shoot(c, 1);
    var picks = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                unawaited(showCaptureShots(context, c, () => picks++)),
            child: const Text('mở'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppPhotoTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ ảnh'));
    await tester.pumpAndSettle();
    expect(c.shots, isEmpty);
    expect(find.text('Đã bỏ ảnh 1.'), findsOneWidget);
    await tester.tap(find.text('Chọn ảnh từ máy'));
    await tester.pumpAndSettle();
    expect(picks, 1);
    expect(find.text('Ảnh, video đã chụp'), findsNothing);
  });
}
