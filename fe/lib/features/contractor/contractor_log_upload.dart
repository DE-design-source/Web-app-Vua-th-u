import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';

/// Gửi một nhật ký theo từng phần cho mạng yếu: ảnh trước (tạo nhật ký), rồi từng video thêm vào nhật ký đó.
/// Phần máy chủ đã nhận không gửi lại; đứt giữa chừng thì lần bấm Tải lên sau gửi tiếp vào đúng nhật ký.
class NtLogUpload {
  NtLogUpload(this._repository);

  final ContractorRepository _repository;
  int? _projectId;
  int? _logId;
  int _photos = 0;
  int _videos = 0;
  List<String> _skipped = const [];
  String _message = '';

  /// Đã có nhật ký trên máy chủ (ảnh đã lưu), còn phần chưa gửi xong.
  bool get started => _logId != null;

  /// Nhật ký đang gửi dở: ghi cùng video chờ trên máy để mở lại app gửi tiếp đúng nhật ký.
  ({int project, int log})? get current => switch ((_projectId, _logId)) {
    (final p?, final l?) => (project: p, log: l),
    _ => null,
  };

  /// Mở lại app: phần còn lại gửi vào nhật ký [log] đã có của dự án [project].
  void resume(int project, int log) {
    _reset(project);
    _logId = log;
  }

  /// [onPhotos] / [onVideo]: phần vừa được nhận, bỏ khỏi hàng chờ của màn chụp.
  Future<NtUploadResult> send(
    int projectId, {
    required String note,
    required NtLogMeta meta,
    required List<UploadFile> photos,
    required List<UploadFile> videos,
    required VoidCallback onPhotos,
    required VoidCallback onVideo,
  }) async {
    if (projectId != _projectId) _reset(projectId);
    var rest = videos;
    if (photos.isNotEmpty || _logId == null) {
      final first = photos.isNotEmpty ? photos : rest.take(1).toList();
      _take(await _post(projectId, note, meta, first));
      if (photos.isNotEmpty) {
        onPhotos();
      } else {
        rest = rest.skip(1).toList();
        onVideo();
      }
    }
    for (final video in rest) {
      _take(await _post(projectId, note, meta, [video]));
      onVideo();
    }
    final result = NtUploadResult(
      logId: _logId,
      photos: _photos,
      videos: _videos,
      skipped: _skipped,
      message: _message,
    );
    _reset(null);
    return result;
  }

  Future<NtUploadResult> _post(
    int projectId,
    String note,
    NtLogMeta meta,
    List<UploadFile> files,
  ) => _repository.addLog(
    projectId,
    note: note,
    meta: meta,
    files: files,
    logId: _logId,
  );

  void _take(NtUploadResult r) {
    _logId ??= r.logId;
    _photos += r.photos;
    _videos += r.videos;
    _skipped = [..._skipped, ...r.skipped];
    if (_message.isEmpty) _message = r.message;
  }

  void _reset(int? projectId) {
    _projectId = projectId;
    _logId = null;
    _photos = 0;
    _videos = 0;
    _skipped = const [];
    _message = '';
  }
}
