import 'package:buildmap/features/dossier/capture_controller.dart';

extension CaptureCountLabel on CaptureController {
  /// "3/5 ảnh", đủ thì "6/5 ảnh ✓".
  String get countLabel =>
      '${shots.length}/$minPhotos ảnh${enough ? ' ✓' : ''}';
}
