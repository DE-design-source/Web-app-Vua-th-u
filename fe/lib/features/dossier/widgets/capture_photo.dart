import 'dart:async';

import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/capture_options.dart';
import 'package:buildmap/features/dossier/photo_similarity.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:buildmap/features/dossier/widgets/capture_stamp.dart';
import 'package:buildmap/shared/ui/app_photo_stamp.dart';
import 'package:image_picker/image_picker.dart';

/// Ảnh vừa chụp [file]: chặn ảnh gần giống ảnh đã chụp, in giờ / vị trí lên ảnh, thêm vào [controller]
/// (AI kiểm ngay), lưu vào máy khi bật. Trả về câu báo (rỗng là được); lỗi lưu vào máy báo qua [onError].
Future<String> addCapturePhoto(
  CaptureController controller,
  XFile file,
  DateTime takenAt, {
  required CaptureOptions? options,
  required void Function(String message) onError,
}) async {
  try {
    final source = await file.readAsBytes();
    final fingerprint = await photoFingerprintOf(source);
    final similar = controller.similarProblem(fingerprint);
    if (similar.isNotEmpty) return similar;
    final bytes = await stampAppPhoto(
      source,
      lines: captureStampLines(controller, takenAt),
      code: newAppStampCode(),
    );
    final problem = controller.addShot(
      'camera_${takenAt.millisecondsSinceEpoch}.png',
      bytes,
      takenAt,
      fingerprint: fingerprint,
    );
    if (problem.isEmpty) {
      unawaited(options?.save(bytes, takenAt).then(onError));
    }
    return problem;
  } on Exception {
    return 'Chưa chụp được, thử lại nhé.';
  }
}

/// Chọn ảnh từ máy (tối đa số ảnh còn thiếu) rồi thêm vào [controller]; trả về câu báo lỗi.
Future<String> pickCapturePhotos(
  ImagePicker picker,
  CaptureController controller,
) async {
  final room = controller.maxPhotos - controller.shots.length;
  if (room <= 0) return '';
  try {
    final files = await picker.pickMultiImage(
      limit: room > 1 ? room : null,
      requestFullMetadata: true,
    );
    controller.addPicked([
      for (final f in files.take(room))
        ShotModel(name: f.name, bytes: await f.readAsBytes()),
    ]);
    return '';
  } on Exception {
    return 'Không mở được ảnh. Kiểm tra quyền truy cập.';
  }
}
