import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/widgets/dossier_update_message.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';
import '../dossier_page_harness.dart';
import '../fake_dossier_repository.dart';

const _stages = ['Xây phần thô', 'Hoàn thiện'];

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
  test('tin cập nhật có mã, địa chỉ, giai đoạn, ảnh đạt, giờ chụp', () {
    final detail = DossierDetailModel.fromJson(_staged());

    expect(
      dossierUpdateMessage(detail, _stages),
      'Cập nhật công trình HS-00012\n'
      'Địa chỉ: 12 Lê Lợi, Đà Nẵng\n'
      'Giai đoạn hiện tại: Xây phần thô (mốc 1/2)\n'
      'Tiếp theo: Hoàn thiện\n'
      'Ảnh đạt: 1/2\n'
      'Chụp gần nhất: 12:30 01/12/2026',
    );
  });

  test('tin cập nhật bỏ dòng giai đoạn khi chưa chọn', () {
    final detail = DossierDetailModel.fromJson(detailJson());
    final text = dossierUpdateMessage(detail, _stages);

    expect(text, isNot(contains('Giai đoạn')));
    expect(text, isNot(contains('Tiếp theo')));
    expect(text, contains('Ảnh đạt: 0/1'));
  });

  testWidgets('gửi Zalo: chép tin cập nhật rồi mở Zalo', (tester) async {
    final copied = _mockPlatform(tester, opened: true);
    await openDossierPage(tester);

    await _tapZalo(tester);

    expect(copied, hasLength(1));
    expect(copied.single, contains('HS-00012'));
    expect(copied.single, contains('12 Lê Lợi, Đà Nẵng'));
    expect(
      find.text('Đã chép nội dung cập nhật. Dán vào Zalo để gửi chủ nhà.'),
      findsOneWidget,
    );
  });

  testWidgets('không mở được Zalo: vẫn chép và hướng dẫn mở tay', (
    tester,
  ) async {
    final copied = _mockPlatform(tester, opened: false);
    await openDossierPage(tester);

    await _tapZalo(tester);

    expect(copied.single, contains('HS-00012'));
    expect(
      find.text('Đã chép nội dung cập nhật. Mở Zalo rồi dán để gửi chủ nhà.'),
      findsOneWidget,
    );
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
