import 'dart:typed_data';

import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/features/dossier/capture_options.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_capture_settings_store.dart';
import '../contractor/fake_gallery_saver.dart';

void main() {
  final bytes = Uint8List.fromList([1, 2, 3]);
  final takenAt = DateTime.utc(2026, 12, 7, 8);

  test('khách bật lưu: ảnh vừa chụp vào thư viện ảnh', () async {
    final gallery = FakeGallerySaver();
    final options = CaptureOptions(
      settings: FakeCaptureSettingsStore(grid: true),
      gallery: gallery,
    );
    await options.load();
    expect(options.grid, isTrue);
    expect(options.saveToDevice, isTrue);

    expect(await options.save(bytes, takenAt), isEmpty);
    expect(
      gallery.saved.single.name,
      'vuathau-${takenAt.millisecondsSinceEpoch}',
    );
  });

  test('tắt lưu, web hoặc không có thư viện ảnh: không lưu', () async {
    final off = FakeGallerySaver();
    final offOptions = CaptureOptions(
      settings: FakeCaptureSettingsStore(saveToDevice: false),
      gallery: off,
    );
    await offOptions.load();
    expect(await offOptions.save(bytes, takenAt), isEmpty);
    expect(off.saved, isEmpty);

    final web = FakeGallerySaver(isSupported: false);
    final webOptions = CaptureOptions(
      settings: FakeCaptureSettingsStore(),
      gallery: web,
    );
    await webOptions.load();
    expect(webOptions.saveToDevice, isFalse);

    final signedIn = CaptureOptions(settings: FakeCaptureSettingsStore());
    await signedIn.load();
    expect(await signedIn.save(bytes, takenAt), isEmpty);
  });

  test('lưu lỗi: trả câu báo lý do', () async {
    final gallery = FakeGallerySaver()
      ..error = const GallerySaveException('máy hết dung lượng.');
    final options = CaptureOptions(
      settings: FakeCaptureSettingsStore(),
      gallery: gallery,
    );
    await options.load();
    expect(
      await options.save(bytes, takenAt),
      'Chưa lưu được ảnh vào máy: máy hết dung lượng.',
    );
  });
}
