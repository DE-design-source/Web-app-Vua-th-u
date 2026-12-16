import 'dart:math' as math;

import 'package:buildmap/core/device/capture_location.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/features/dossier/capture_checks.dart';
import 'package:buildmap/features/dossier/capture_pending.dart';
import 'package:buildmap/features/dossier/capture_rejects.dart';
import 'package:buildmap/features/dossier/capture_submit.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter/foundation.dart';

/// Gom ảnh, video rồi tải lên: ảnh theo lô (tạo hồ sơ khi chưa có [dossierId]), sau đó từng video.
class CaptureController extends ChangeNotifier
    with CaptureLocation, CaptureChecks, CapturePending, CaptureSubmit {
  CaptureController({
    required this._repository,
    required this._location,
    required this.maxPhotos,
    required this.minPhotos,
    required this.maxVideos,
    this.dossierId,
    this.checkPhotos = false,
    this.pendingStore = const NoPendingMediaStore(),
  });

  static const int _batch = 4;
  static const int maxVideoBytes = 100 * 1024 * 1024;

  final DossierRepository _repository;
  final LocationService _location;
  @override
  final PendingMediaStore pendingStore;

  /// Nhờ AI kiểm ảnh ngay sau khi chụp; tắt với khách, bật khi khách đăng nhập giữa chừng.
  bool checkPhotos;
  final int maxPhotos;
  final int minPhotos;
  final int maxVideos;
  bool _disposed = false;

  /// Ảnh của lô tạo hồ sơ đã gửi mà chưa rõ kết quả (mất mạng): máy chủ có thể đã nhận.
  final Set<ShotModel> _unsure = Set.identity();
  final CaptureRejects _rejects = CaptureRejects();
  @override
  int? dossierId;
  @override
  List<ShotModel> shots = const [];
  @override
  List<UploadFile> videos = const [];

  @override
  bool uploading = false;
  int uploaded = 0;
  String error = '';

  /// Lý do ảnh, video không được nhận, kể cả ở những lần tải lỗi trước đó.
  List<String> get messages => List.unmodifiable(_rejects.notes);

  bool get full => shots.length >= maxPhotos;
  bool get videosFull => videos.length >= maxVideos;
  @override
  bool get hasMedia => shots.isNotEmpty || videos.isNotEmpty;

  /// Đã đủ số ảnh tối thiểu để gửi.
  bool get enough => shots.length >= minPhotos;

  /// "3/5 ảnh", đủ thì "6/5 ảnh ✓"; thêm số video khi có.
  String get countLabel {
    final photos = '${shots.length}/$minPhotos ảnh${enough ? ' ✓' : ''}';
    return videos.isEmpty ? photos : '$photos · ${videos.length} video';
  }

  @override
  LocationService get locationService => _location;

  @override
  Future<String> geocode(double lat, double lng) =>
      _repository.geocode(lat, lng);

  /// Khách vừa đăng nhập: điền địa chỉ cho ảnh đã chụp, mỗi ảnh theo đúng nơi của nó.
  Future<void> refreshAddress() async {
    final here = location?.position;
    if (address.isEmpty && here == null) await locate();
    if (address.isEmpty && here != null) address = await _addressOf(here);
    final before = shots;
    final filled = await fillShotAddresses(before, place, _addressOf);
    shots = replaceShots(shots, before, filled);
    _notify();
  }

  /// Rỗng khi chưa đổi được (khách chưa đăng nhập, mất mạng): ảnh vẫn có toạ độ.
  Future<String> _addressOf(DevicePosition p) async {
    try {
      return await geocode(p.lat, p.lng);
    } on ApiException {
      return '';
    }
  }

  Future<void> openSettings() => _location.openSettings();

  /// Thêm ảnh vừa chụp tại [at] (mặc định vị trí hiện tại); trả về lý do khi không nhận
  /// (đủ ảnh, gần giống ảnh đã chụp), rỗng khi nhận.
  String addShot(
    String name,
    Uint8List bytes,
    DateTime takenAt, {
    Uint8List? fingerprint,
    CapturePlace? at,
  }) {
    if (full) return 'Đã đủ $maxPhotos ảnh, ảnh vừa chụp không được thêm.';
    final problem = similarProblem(fingerprint);
    if (problem.isNotEmpty) return problem;
    final taken = at ?? place;
    final shot = ShotModel(
      name: name,
      bytes: bytes,
      takenAt: takenAt,
      position: taken.position,
      address: taken.address,
      fingerprint: fingerprint,
    );
    addPicked([shot]);
    if (checkPhotos) checkShot(shot);
    return '';
  }

  void addPicked(List<ShotModel> more) {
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
  @override
  Future<bool> upload() async {
    if (uploading || !hasMedia) return false;
    uploading = true;
    uploaded = 0;
    error = '';
    final hadShots = shots.isNotEmpty;
    _rejects.number(shots);
    _notify();
    try {
      while (shots.isNotEmpty) {
        final batch = _nextBatch();
        await _send(batch);
        shots = shots.where((s) => !batch.contains(s)).toList();
        uploaded += batch.length;
        _notify();
      }
      final id = dossierId;
      if (id == null) {
        error = _rejects.takeNoDossier(hadShots, videos.isNotEmpty);
      } else {
        await _sendVideos(id);
      }
    } on ApiException catch (e) {
      error = e.message;
    }
    uploading = false;
    _notify();
    return error.isEmpty;
  }

  Future<void> _sendVideos(int id) async {
    while (videos.isNotEmpty) {
      final result = await _repository.addVideo(id, videos.first);
      _rejects.add(result.messages);
      videos = videos.skip(1).toList();
      uploaded += 1;
      _notify();
    }
  }

  /// Lô tạo hồ sơ chưa rõ kết quả thì gửi lại đúng những ảnh đó trước: máy chủ trả hồ sơ
  /// đã tạo mà không nhận thêm ảnh, trộn ảnh mới vào là mất ảnh mới.
  List<ShotModel> _nextBatch() {
    final again = dossierId == null
        ? shots.where(_unsure.contains).toList()
        : const <ShotModel>[];
    return again.isNotEmpty ? again : shots.take(_batch).toList();
  }

  Future<void> _send(List<ShotModel> batch) async {
    final id = dossierId;
    try {
      final result = id == null
          ? await _repository.create(batch, requestId: createRequestId)
          : await _repository.addPhotos(id, batch);
      dossierId = result.dossierId ?? id;
      if (id == null && result.added == 0 && dossierId != null) {
        // Hồ sơ đã tạo từ lần gửi trước: ảnh không nằm trong lần đó thì thêm vào.
        if (!batch.any(_unsure.contains)) await _send(batch);
      } else if (result.added == 0 && result.messages.isEmpty) {
        _rejects.add([result.message]);
      } else {
        _rejects.add(result.messages, batch);
      }
    } on ApiException catch (e) {
      // Một lô bị chặn (vd. ảnh trùng) thì báo lý do, vẫn gửi tiếp lô sau.
      if (e.status != 400 && e.status != 409) {
        if (dossierId == null) _unsure.addAll(batch);
        rethrow;
      }
      _rejects.add([e.message]);
    }
  }

  @override
  DossierRepository get checkRepository => _repository;

  @override
  bool get closed => _disposed;

  @override
  void notifyChecks() => _notify();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
