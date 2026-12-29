import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:buildmap/shared/ui/app_photo_stamp.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _photo(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF808080),
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

Future<ui.Image> _decode(Uint8List bytes) async =>
    (await (await ui.instantiateImageCodec(bytes)).getNextFrame()).image;

void main() {
  testWidgets('in chữ vào ảnh: đổi điểm ảnh ở góc dưới, giữ kích thước', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final source = await _photo(640, 480);
      final stamped = await stampAppPhoto(
        source,
        lines: const ['Thứ tư, 02 tháng 12,2026 11:53', '10.778767°N'],
        code: 'ABCDEFGHJKLMNP',
      );
      final before = await _decode(source);
      final after = await _decode(stamped);
      expect((after.width, after.height), (640, 480));
      final a = await before.toByteData();
      final b = await after.toByteData();
      expect(a!.buffer.asUint8List(), isNot(b!.buffer.asUint8List()));
    });
  });

  testWidgets('nhật ký nhà thầu: in tên công ty, logo hỏng vẫn in được', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final source = await _photo(480, 640);
      for (final brand in [
        const AppStampBrand(
          name: 'Công ty TNHH Xây dựng Hùng Phát',
          badge: true,
        ),
        AppStampBrand(
          name: 'Hùng Phát',
          logo: Uint8List.fromList([1, 2, 3]),
          scale: 1.25,
        ),
        AppStampBrand(name: '', logo: await _photo(200, 80), scale: 0.8),
      ]) {
        final stamped = await stampAppPhoto(
          source,
          lines: const ['Thứ bảy, 05 tháng 12, 2026 09:30', '16.05°N, 108.2°E'],
          code: 'ABC',
          brand: brand,
        );
        final after = await _decode(stamped);
        expect((after.width, after.height), (480, 640));
        final a = await (await _decode(source)).toByteData();
        final b = await after.toByteData();
        expect(a!.buffer.asUint8List(), isNot(b!.buffer.asUint8List()));
      }
    });
  });

  testWidgets('ảnh in chữ là JPEG, nhẹ hơn hẳn PNG cùng cỡ', (tester) async {
    await tester.runAsync(() async {
      final source = await _photo(1200, 900);
      final stamped = await stampAppPhoto(
        source,
        lines: const ['Thứ tư, 02 tháng 12,2026 11:53'],
        code: 'ABC',
      );
      expect(stamped.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
      final image = await _decode(stamped);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(stamped.length, lessThan(png?.lengthInBytes ?? 0));
    });
  });

  testWidgets('ảnh lớn được thu về cạnh dài tối đa', (tester) async {
    await tester.runAsync(() async {
      final stamped = await stampAppPhoto(
        await _photo(2000, 1000),
        lines: const ['x'],
        code: 'ABC',
        maxSide: 1000,
      );
      final image = await _decode(stamped);
      // thu về 1000x500 rồi cắt giữa về 4:3
      expect((image.width, image.height), (667, 500));
    });
  });

  testWidgets('ảnh dọc 9:16 cắt giữa về 3:4, ảnh ngang 16:9 về 4:3', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final (w, h, ow, oh) in [
        (540, 960, 540, 720),
        (960, 540, 720, 540),
      ]) {
        final stamped = await stampAppPhoto(
          await _photo(w, h),
          lines: const ['x'],
          code: 'ABC',
        );
        final image = await _decode(stamped);
        expect((image.width, image.height), (ow, oh));
      }
    });
  });

  test('vùng cắt nằm giữa ảnh', () {
    expect(
      appPhotoCropRect(1080, 1920),
      const ui.Rect.fromLTWH(0, 240, 1080, 1440),
    );
    expect(
      appPhotoCropRect(1920, 1080),
      const ui.Rect.fromLTWH(240, 0, 1440, 1080),
    );
    expect(appPhotoCropRect(300, 400), const ui.Rect.fromLTWH(0, 0, 300, 400));
  });

  testWidgets('ảnh nguồn hỏng (trong suốt) thì báo lỗi, không trả ảnh trống', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawRect(
        const ui.Rect.fromLTWH(0, 0, 4, 4),
        ui.Paint()..color = const ui.Color(0xFFC0BABC),
      );
      final image = await recorder.endRecording().toImage(400, 300);
      final blank = await image.toByteData(format: ui.ImageByteFormat.png);
      await expectLater(
        stampAppPhoto(
          blank!.buffer.asUint8List(),
          lines: const ['x'],
          code: 'ABC',
          attempts: 2,
        ),
        throwsA(isA<AppPhotoStampException>()),
      );
    });
  });

  test('nhận ra ảnh gần như trong suốt', () {
    ByteData rgba(int pixels, int opaque) {
      final data = ByteData(pixels * 4);
      for (var i = 0; i < opaque; i++) {
        data.setUint8(i * 4 + 3, 255);
      }
      return data;
    }

    expect(isBrokenRgba(rgba(10000, 10000)), isFalse);
    expect(isBrokenRgba(rgba(10000, 100)), isTrue);
    expect(isBrokenRgba(rgba(10000, 9000)), isTrue);
    expect(isBrokenRgba(ByteData(0)), isTrue);
  });

  test('mã xác thực 14 ký tự, không có ký tự dễ nhầm', () {
    final code = newAppStampCode();
    expect(code, hasLength(14));
    expect(code, matches(RegExp(r'^[A-HJ-NP-Z2-9]+$')));
  });
}
