import 'package:buildmap/features/dossier/capture_controller.dart';

extension CaptureCountLabel on CaptureController {
  /// "3/5 ảnh", đủ thì "6/5 ảnh ✓"; thêm số video khi có.
  String get countLabel {
    final photos = '${shots.length}/$minPhotos ảnh${enough ? ' ✓' : ''}';
    return videos.isEmpty ? photos : '$photos · ${videos.length} video';
  }
}
