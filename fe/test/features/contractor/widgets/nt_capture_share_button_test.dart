import 'dart:typed_data';

import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_share_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_photo_share.dart';

final List<({String name, Uint8List bytes})> _photos = [
  (name: 'a.jpg', bytes: Uint8List.fromList([1])),
  (name: 'b.jpg', bytes: Uint8List.fromList([2])),
];

Future<void> _pump(WidgetTester tester, FakePhotoShare share) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: NtCaptureShareButton(photos: _photos, share: share),
        ),
      ),
    );

void main() {
  testWidgets('bấm Chia sẻ thì mở bảng chia sẻ đủ ảnh', (tester) async {
    final share = FakePhotoShare();
    await _pump(tester, share);
    await tester.tap(find.text('Chia sẻ'));
    await tester.pumpAndSettle();
    expect(share.shared, [
      ['a.jpg', 'b.jpg'],
    ]);
    // iPad neo bảng chia sẻ vào vùng của nút.
    expect(share.origins.single, isNotNull);
    expect(share.origins.single?.isEmpty, isFalse);
  });

  testWidgets('không mở được thì báo lý do', (tester) async {
    await _pump(tester, FakePhotoShare(problem: 'Trình duyệt chặn.'));
    await tester.tap(find.text('Chia sẻ'));
    await tester.pumpAndSettle();
    expect(find.text('Trình duyệt chặn.'), findsOneWidget);
  });

  testWidgets('máy không chia sẻ được tệp: không hiện nút', (tester) async {
    await _pump(tester, FakePhotoShare(isSupported: false));
    expect(find.text('Chia sẻ'), findsNothing);
  });
}
