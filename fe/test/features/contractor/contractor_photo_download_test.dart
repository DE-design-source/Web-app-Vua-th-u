import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/features/contractor/contractor_photo_download.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_contractor_repository.dart';
import 'fake_gallery_saver.dart';

void main() {
  test('tải ảnh gốc rồi lưu vào thư viện ảnh', () async {
    final repo = FakeContractorRepository();
    final gallery = FakeGallerySaver();
    final message = await NtPhotoDownload(repo, gallery).save(31);
    expect(repo.calls, ['photoBytes 31']);
    expect(gallery.saved.single.bytes, [1, 2, 3]);
    expect(message, 'Đã lưu ảnh vào thư viện ảnh (album Vua Thầu).');
  });

  test('lỗi tải hoặc lỗi lưu trả câu báo', () async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Mất mạng.');
    final gallery = FakeGallerySaver();
    final download = NtPhotoDownload(repo, gallery);
    expect(await download.save(31), 'Mất mạng.');
    gallery.error = const GallerySaveException('máy hết dung lượng.');
    expect(
      await download.save(31),
      'Chưa lưu được ảnh vào máy: máy hết dung lượng.',
    );
    expect(download.isSupported, isTrue);
  });
}
