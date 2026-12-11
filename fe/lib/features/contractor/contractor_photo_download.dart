import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';

/// "Tải ảnh về máy" ở màn xem ảnh nhật ký: tải ảnh gốc rồi lưu vào thư viện ảnh (album Vua Thầu).
class NtPhotoDownload {
  const NtPhotoDownload(this._repo, this._gallery);

  final ContractorRepository _repo;
  final GallerySaver _gallery;

  /// false trên web: không có thư viện ảnh, ẩn nút tải.
  bool get isSupported => _gallery.isSupported;

  /// Câu báo sau khi tải: đã lưu, hoặc lý do lỗi.
  Future<String> save(int photoId) async {
    try {
      final bytes = await _repo.photoBytes(photoId);
      await _gallery.saveImage(bytes, name: 'vuathau-$photoId');
      return 'Đã lưu ảnh vào thư viện ảnh (album Vua Thầu).';
    } on ApiException catch (e) {
      return e.message;
    } on GallerySaveException catch (e) {
      return 'Chưa lưu được ảnh vào máy: ${e.message}';
    }
  }
}
