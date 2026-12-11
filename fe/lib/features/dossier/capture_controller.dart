import 'dart:math' as math;

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/request_id.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:buildmap/features/dossier/photo_similarity.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter/foundation.dart';

/// Gom ảnh, video rồi tải lên: ảnh theo lô (tạo hồ sơ khi chưa có [dossierId]), sau đó từng video.
class CaptureController extends ChangeNotifier {
  CaptureController({
    required this._repository,
    required this._location,
    required this.maxPhotos,
    required this.minPhotos,
    required this.maxVideos,
    this.dossierId,
  });

  static const int _batch = 4;
  static const int maxVideoBytes = 100 * 1024 * 1024;

  final DossierRepository _repository;
  final LocationService _location;
  final int maxPhotos;
  final int minPhotos;
  final int maxVideos;
  bool _disposed = false;
  final String _createId = newRequestId(); // gửi lại lô tạo hồ sơ cùng mã

  int? dossierId;
  List<ShotModel> shots = const [];
  List<UploadFile> videos = const [];
  LocationResult? location;

  /// Địa chỉ máy chủ đổi từ vị trí hiện tại; in lên ảnh và gửi kèm ảnh.
  String address = '';
  bool locating = false;
  bool uploading = false;
  int uploaded = 0;
  String error = '';
  List<String> messages = const [];

  bool get full => shots.length >= maxPhotos;
  bool get videosFull => videos.length >= maxVideos;
  bool get hasMedia => shots.isNotEmpty || videos.isNotEmpty;

  /// Đã có GPS: chỉ khi đó mới chụp ảnh được (ảnh không vị trí không được tính).
  bool get hasPosition => location?.position != null;

  /// Đã đủ số ảnh tối thiểu để gửi.
  bool get enough => shots.length >= minPhotos;

  /// "3/5 ảnh", đủ thì "6/5 ảnh ✓"; thêm số video khi có.
  String get countLabel {
    final photos = '${shots.length}/$minPhotos ảnh${enough ? ' ✓' : ''}';
    return videos.isEmpty ? photos : '$photos · ${videos.length} video';
  }

  Future<void> locate() async {
    if (locating) return;
    locating = true;
    _notify();
    location = await _location.current();
    locating = false;
    _notify();
    final p = location?.position;
    if (p == null) return;
    try {
      address = await _repository.geocode(p.lat, p.lng);
    } on ApiException {
      address = '';
    }
    _notify();
  }

  /// Khách vừa đăng nhập: lấy lại địa chỉ (trước đó /geocode cần đăng nhập), điền cho ảnh chụp chưa có.
  Future<void> refreshAddress() async {
    final p = location?.position;
    if (address.isEmpty && p == null) await locate();
    if (address.isEmpty && p != null) {
      try {
        address = await _repository.geocode(p.lat, p.lng);
      } on ApiException {
        address = '';
      }
    }
    if (address.isEmpty) return;
    shots = [
      for (final s in shots)
        s.address.isEmpty && s.position != null
            ? ShotModel(
                name: s.name,
                bytes: s.bytes,
                takenAt: s.takenAt,
                position: s.position,
                address: address,
                fingerprint: s.fingerprint,
              )
            : s,
    ];
    _notify();
  }

  Future<void> openSettings() => _location.openSettings();

  /// Thêm ảnh vừa chụp; trả về lý do khi không nhận (gần giống ảnh đã chụp), rỗng khi nhận.
  String addShot(
    String name,
    Uint8List bytes,
    DateTime takenAt, {
    Uint8List? fingerprint,
  }) {
    final problem = similarProblem(fingerprint);
    if (problem.isNotEmpty) return problem;
    _add([
      ShotModel(
        name: name,
        bytes: bytes,
        takenAt: takenAt,
        position: location?.position,
        address: address,
        fingerprint: fingerprint,
      ),
    ]);
    return '';
  }

  /// Lời nhắc khi [fingerprint] quá giống một ảnh đã chụp; rỗng khi khác hẳn hoặc không có dấu ảnh.
  String similarProblem(Uint8List? fingerprint) {
    if (fingerprint == null) return '';
    for (var i = 0; i < shots.length; i++) {
      final other = shots[i].fingerprint;
      if (other != null &&
          photoSimilarity(fingerprint, other) >= similarPhotoScore) {
        final label = '${i + 1}'.padLeft(2, '0');
        return 'Ảnh này gần giống ảnh $label vừa chụp, đổi góc chụp nhé.';
      }
    }
    return '';
  }

  void addPicked(List<ShotModel> picked) => _add(picked);

  void _add(List<ShotModel> more) {
    shots = [...shots, ...more.take(math.max(0, maxPhotos - shots.length))];
    _notify();
  }

  void removeAt(int index) {
    shots = [...shots]..removeAt(index);
    _notify();
  }

  /// Thêm video chờ tải; trả về lý do khi không nhận, rỗng khi nhận.
  String addVideo(UploadFile video) {
    if (videosFull) return 'Tối đa $maxVideos video.';
    if (video.bytes.length > maxVideoBytes) return 'Video tối đa 100 MB.';
    videos = [...videos, video];
    _notify();
    return '';
  }

  void removeVideoAt(int index) {
    videos = [...videos]..removeAt(index);
    _notify();
  }

  /// true khi đã tải xong mọi ảnh, video và có hồ sơ; phần tải lỗi vẫn còn để thử lại.
  Future<bool> upload() async {
    if (uploading || !hasMedia) return false;
    uploading = true;
    uploaded = 0;
    error = '';
    final notes = <String>[];
    final hadShots = shots.isNotEmpty;
    _notify();
    try {
      while (shots.isNotEmpty) {
        final batch = shots.take(_batch).toList();
        notes.addAll(await _send(batch));
        shots = shots.skip(batch.length).toList();
        uploaded += batch.length;
        _notify();
      }
      final id = dossierId;
      if (id == null) {
        error = _noDossier(notes, hadShots);
      } else {
        await _sendVideos(id, notes);
      }
    } on ApiException catch (e) {
      error = e.message;
    }
    messages = notes;
    uploading = false;
    _notify();
    return error.isEmpty;
  }

  String _noDossier(List<String> notes, bool hadShots) {
    const why = 'Video chưa tải: hồ sơ cần ít nhất 1 ảnh được nhận.';
    if (!hadShots) return why;
    final base = notes.isEmpty
        ? 'Không ảnh nào được nhận.'
        : 'Không ảnh nào được nhận:\n${notes.join('\n')}';
    return videos.isEmpty ? base : '$base\n$why';
  }

  Future<void> _sendVideos(int id, List<String> notes) async {
    while (videos.isNotEmpty) {
      final result = await _repository.addVideo(id, videos.first);
      notes.addAll(result.messages);
      videos = videos.skip(1).toList();
      uploaded += 1;
      _notify();
    }
  }

  Future<List<String>> _send(List<ShotModel> batch) async {
    final id = dossierId;
    try {
      final result = id == null
          ? await _repository.create(batch, requestId: _createId)
          : await _repository.addPhotos(id, batch);
      dossierId = result.dossierId ?? id;
      if (result.added == 0 && result.messages.isEmpty) {
        return [result.message];
      }
      return result.messages;
    } on ApiException catch (e) {
      // Một lô bị chặn (vd. ảnh trùng) thì báo lý do, vẫn gửi tiếp lô sau.
      if (e.status != 400 && e.status != 409) rethrow;
      return [e.message];
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
