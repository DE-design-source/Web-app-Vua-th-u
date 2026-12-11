import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../dossier_page_harness.dart';
import '../fake_dossier_repository.dart';

/// Hồ sơ đang ở giai đoạn đầu, có 2 ảnh.
Map<String, Object?> _staged() {
  final base = detailJson();
  return {
    ...base,
    'house': {
      ...base['house']! as Map<String, Object?>,
      'stage': 'Xây phần thô',
    },
    'photos': [
      ...base['photos']! as List<Object?>,
      {
        'id': 102,
        'house_id': 12,
        'exif_time': '2026-12-01 12:30',
        'lat': 16.0,
        'lng': 108.0,
        'address': '',
        'problems': <String>[],
      },
    ],
    'valid': 1,
  };
}

/// Ghi nội dung chép vào bộ nhớ tạm; [opened] là kết quả mở Zalo.
List<String> _mockPlatform(WidgetTester tester, {required bool opened}) {
  final copied = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      final args = call.arguments as Map<Object?, Object?>;
      copied.add(args['text']! as String);
    }
    return null;
  });
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');
  messenger.setMockMethodCallHandler(launcher, (call) async => opened);
  addTearDown(() {
    messenger
      ..setMockMethodCallHandler(SystemChannels.platform, null)
      ..setMockMethodCallHandler(launcher, null);
  });
  return copied;
}

Future<void> _tapZalo(WidgetTester tester) async {
  final share = find.text('Gửi cập nhật cho chủ nhà qua Zalo');
  await tester.ensureVisible(share);
  await tester.pumpAndSettle();
  await tester.tap(share);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'nút Zalo mở Báo cáo cho khách hàng: nhập SĐT chủ nhà, chép lời nhắn rồi mở chat Zalo',
    (tester) async {
      final copied = _mockPlatform(tester, opened: true);
      await openDossierPage(tester);

      await _tapZalo(tester);

      expect(find.text('Báo cáo cho khách hàng'), findsOneWidget);
      expect(find.text('HS-00012 · gửi cập nhật cho chủ nhà'), findsOneWidget);
      expect(find.text('XEM TRƯỚC BÁO CÁO'), findsOneWidget);
      await tester.enterText(find.byType(EditableText).at(1), '0912 345 678');
      await tester.tap(find.text('Gửi qua Zalo'));
      await tester.pumpAndSettle();

      expect(copied.single, startsWith('Chào anh/chị, em là cộng tác viên'));
      expect(copied.single, contains('công trình 12 Lê Lợi, Đà Nẵng'));
      expect(
        find.text(
          'Đã chép lời nhắn. Trong Zalo, chạm giữ ô nhập tin, chọn Dán rồi gửi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Gửi lại qua Zalo'), findsOneWidget);
      expect(find.text('0912 345 678'), findsOneWidget);
    },
  );

  testWidgets('báo cáo: chưa nhập SĐT thì báo dưới ô, không chép', (
    tester,
  ) async {
    final copied = _mockPlatform(tester, opened: false);
    await openDossierPage(tester);

    await _tapZalo(tester);
    await tester.tap(find.text('Gửi qua Zalo'));
    await tester.pumpAndSettle();

    expect(find.text('Nhập SĐT Zalo của chủ nhà.'), findsOneWidget);
    expect(copied, isEmpty);
  });

  testWidgets('hồ sơ không sửa được vẫn có nút gửi Zalo', (tester) async {
    final repository = FakeDossierRepository()
      ..detailData = () => detailJson(status: 'cho_duyet', editable: false);
    await openDossierPage(tester, repository: repository);

    expect(find.text('Gửi cập nhật cho chủ nhà qua Zalo'), findsOneWidget);
    expect(find.text('Chụp thêm bằng camera'), findsNothing);
  });

  testWidgets('chip nhật ký mở màn xem ảnh từ ảnh 1', (tester) async {
    final repository = FakeDossierRepository()..detailData = _staged;
    await openDossierPage(tester, repository: repository);

    expect(find.text('Xem ảnh nhật ký công trình'), findsOneWidget);
    final chip = find.text('1. Xây phần thô · 1 bộ');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();

    expect(find.text('Ảnh 1 / 2'), findsOneWidget);
  });
}
