import 'dart:typed_data';

import 'package:buildmap/core/device/voice_recorder.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_panel.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_voice_note.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_appraisal_repository.dart';

class FakeVoiceRecorder implements VoiceRecorder {
  VoiceFailure? startFailure;
  int starts = 0;
  int cancels = 0;

  @override
  Future<void> start() async {
    final failure = startFailure;
    if (failure != null) throw VoiceRecorderException(failure);
    starts++;
  }

  @override
  Future<VoiceClip> stop() async =>
      VoiceClip(Uint8List.fromList([1, 2, 3, 4]), 'audio/aac');

  @override
  Future<void> cancel() async => cancels++;
}

Future<void> _open(
  WidgetTester tester,
  FakeAppraisalRepository repo,
  FakeVoiceRecorder recorder,
) async {
  tester.view.physicalSize = const Size(360, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: AppraisalPanel(
            repository: repo,
            houseId: 12,
            recorder: recorder,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

TextField _noteField(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField).first);

void main() {
  testWidgets('ghi âm, AI chép lời, sửa rồi OK thì thêm vào ghi chú', (
    tester,
  ) async {
    final repo = FakeAppraisalRepository()
      ..sheet = appraisalJson(note: 'Đã xem móng');
    final recorder = FakeVoiceRecorder();
    await _open(tester, repo, recorder);

    await tester.tap(find.text('Ghi âm'));
    await tester.pump();
    expect(find.text('Đang ghi 0:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Đang ghi 0:02'), findsOneWidget);

    await tester.tap(find.text('Dừng'));
    await tester.pumpAndSettle();
    expect(repo.transcribes, [(4, 'audio/aac')]);
    expect(find.text('Lời AI chép (sửa được)'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Tường nứt chân cột 2');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(
      _noteField(tester).controller?.text,
      'Đã xem móng\nTường nứt chân cột 2',
    );
    expect(find.text('Ghi âm'), findsOneWidget);
    expect(repo.saves, isEmpty);

    await tester.tap(find.text('Lưu thẩm định'));
    await tester.pumpAndSettle();
    expect(repo.saves.single.$2, 'Đã xem móng\nTường nứt chân cột 2');
  });

  testWidgets('Huỷ thì ghi chú giữ nguyên', (tester) async {
    final repo = FakeAppraisalRepository();
    await _open(tester, repo, FakeVoiceRecorder());

    await tester.tap(find.text('Ghi âm'));
    await tester.pump();
    await tester.tap(find.text('Dừng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Huỷ'));
    await tester.pumpAndSettle();

    expect(_noteField(tester).controller?.text, '');
    expect(find.text('Ghi âm'), findsOneWidget);
  });

  testWidgets('không cho micro thì báo, không ghi', (tester) async {
    final recorder = FakeVoiceRecorder()..startFailure = VoiceFailure.denied;
    await _open(tester, FakeAppraisalRepository(), recorder);

    await tester.tap(find.text('Ghi âm'));
    await tester.pump();

    expect(
      find.text(
        'Chưa được dùng micro. Cho phép micro cho ứng dụng rồi thử lại.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Đang ghi'), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('AI lỗi hoặc không nghe thấy thì báo và quay về nút Ghi âm', (
    tester,
  ) async {
    final repo = FakeAppraisalRepository()..spoken = '';
    await _open(tester, repo, FakeVoiceRecorder());

    await tester.tap(find.text('Ghi âm'));
    await tester.pump();
    await tester.tap(find.text('Dừng'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Không nghe thấy lời nói.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 10));

    repo.nextError = const ApiException('AI chưa chép lời được.');
    await tester.tap(find.text('Ghi âm'));
    await tester.pump();
    await tester.tap(find.text('Dừng'));
    await tester.pump();
    await tester.pump();
    expect(find.text('AI chưa chép lời được.'), findsOneWidget);
    expect(find.text('Ghi âm'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('rời trang khi đang ghi thì bỏ đoạn ghi', (tester) async {
    final recorder = FakeVoiceRecorder();
    await _open(tester, FakeAppraisalRepository(), recorder);
    await tester.tap(find.text('Ghi âm'));
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    expect(recorder.cancels, 1);
  });

  test('thêm lời vào cuối ghi chú, cắt theo giới hạn', () {
    expect(appendVoiceText('', 'A', 10), 'A');
    expect(appendVoiceText('Có sẵn  \n', 'B', 50), 'Có sẵn\nB');
    expect(appendVoiceText('12345', 'abcdef', 8), '12345\nab');
  });
}
