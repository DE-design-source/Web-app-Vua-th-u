import 'dart:async';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:flutter/foundation.dart';

class DossierDetailController extends ChangeNotifier {
  DossierDetailController(
    this._repository,
    this.id, {
    this.aiPollEvery = const Duration(seconds: 4),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Hỏi lại tối đa chừng này lần (khoảng 3 phút) khi AI đang đọc ảnh.
  static const int maxAiPolls = 45;

  final DossierRepository _repository;
  final int id;
  final Duration aiPollEvery;
  final DateTime Function() _clock;
  bool _disposed = false;
  Timer? _aiTimer;
  int _aiPolls = 0;
  Timer? _lockTimer;

  /// Hạn sửa ảnh mà hẹn giờ khoá đã chạy (giờ máy có thể chậm hơn hẹn giờ).
  DateTime? _lockedAt;

  /// CTV đã bấm "Sửa ảnh" trên hồ sơ vừa gửi.
  bool editingPhotos = false;

  /// Hết hạn sửa ảnh khi đang sửa (trang báo cho người dùng).
  VoidCallback? onPhotoEditLocked;

  /// Gọi khi hồ sơ được tải lại (tự hỏi lại, kéo làm mới, xoá ảnh...) mà AI đã đọc xong:
  /// bản trước, bản mới.
  void Function(DossierDetailModel before, DossierDetailModel after)? onAiDone;

  DossierDetailModel? detail;
  bool loading = true;
  String loadError = '';

  /// Máy chủ báo 404: hồ sơ đã xoá hoặc không thuộc tài khoản này.
  bool notFound = false;

  /// Việc đang chạy: save, submit, video, delete; rỗng là rảnh.
  String busy = '';
  String error = '';
  Map<String, String> fieldErrors = const {};

  /// Đã thay đổi gì để trang danh sách cần tải lại.
  bool changed = false;

  Map<String, String> get photoHeaders => _repository.photoHeaders;
  String photoUrl(int photoId, {bool card = false}) =>
      _repository.photoUrl(photoId, card: card);
  Uri videoUri(String path) => _repository.videoUri(path);

  /// Hồ sơ đã gửi còn sửa ảnh được tới lúc này (theo giờ máy; máy chủ vẫn
  /// kiểm lại mỗi lần thêm / xoá); null là không có hoặc đã khoá.
  DateTime? get photoEditUntil {
    final until = detail?.editUntil;
    if (until == null || until == _lockedAt || !_clock().isBefore(until)) {
      return null;
    }
    return until;
  }

  /// Thêm / xoá ảnh, video được: hồ sơ đang soạn, hoặc đang "Sửa ảnh" còn hạn.
  bool get mediaEditable =>
      detail?.editable == true || (editingPhotos && photoEditUntil != null);

  /// Bấm "Sửa ảnh": false khi đã hết hạn.
  bool startPhotoEdit() {
    editingPhotos = photoEditUntil != null;
    _notify();
    return editingPhotos;
  }

  void stopPhotoEdit() {
    editingPhotos = false;
    _notify();
  }

  /// Hẹn giờ khoá sửa ảnh đúng lúc hết hạn để nút "Sửa ảnh" tự ẩn.
  void _watchLock() {
    _lockTimer?.cancel();
    final until = photoEditUntil;
    if (_disposed || until == null) {
      editingPhotos = false;
      return;
    }
    _lockTimer = Timer(until.difference(_clock()), () {
      final wasEditing = editingPhotos;
      _lockedAt = until;
      editingPhotos = false;
      _notify();
      if (wasEditing && !_disposed) onPhotoEditLocked?.call();
    });
  }

  Future<void> load() async {
    loading = detail == null;
    loadError = '';
    _notify();
    try {
      await _reload();
      notFound = false;
    } on ApiException catch (e) {
      loadError = e.message;
      notFound = e.status == 404;
    }
    loading = false;
    _watchLock();
    _notify();
    _watchAi();
  }

  Future<void> _reload() async => _show(await _repository.detail(id));

  void _show(DossierDetailModel next) {
    final before = detail;
    detail = next;
    if (before == null || _disposed || next.dossier.aiReading) return;
    onAiDone?.call(before, next);
  }

  /// AI đọc ảnh chạy nền trên máy chủ: hỏi lại tới khi đọc xong để hiện kết quả.
  void _watchAi() {
    _aiTimer?.cancel();
    if (_disposed || detail?.dossier.aiReading != true) return;
    if (_aiPolls >= maxAiPolls) return;
    _aiTimer = Timer(aiPollEvery, () => unawaited(_pollAi()));
  }

  Future<void> _pollAi() async {
    _aiPolls++;
    try {
      final next = await _repository.detail(id);
      if (_disposed || busy.isNotEmpty) return;
      _show(next);
      _watchLock();
      _notify();
    } on ApiException {
      // Mạng chập chờn: thử lại ở lượt sau, giữ dữ liệu đang hiện.
    }
    _watchAi();
  }

  Future<bool> save(DossierFields fields) =>
      _run('save', () async => detail = await _repository.save(id, fields));

  /// Chưa đủ điều kiện gửi (`not_submitted`) thì máy chủ vẫn đã lưu thông tin:
  /// tải lại hồ sơ để số mục còn thiếu và bản đã lưu đúng rồi mới báo lỗi.
  ///
  /// Thiếu loại công trình hoặc số tầng thì chặn ngay, không gọi máy chủ:
  /// [fieldErrors] chỉ ô thiếu để trang cuộn tới.
  Future<bool> submit(DossierFields fields) async {
    final gaps = fields.submitGaps;
    if (gaps.isEmpty) return _submit(fields);
    if (busy.isNotEmpty) return false;
    error = submitGapMessage(gaps);
    fieldErrors = gaps;
    _notify();
    return false;
  }

  Future<bool> _submit(DossierFields fields) => _run('submit', () async {
    try {
      detail = await _repository.submit(id, fields);
    } on ApiException catch (e) {
      if (e.code == 'not_submitted') await _reloadQuietly();
      rethrow;
    }
  });

  Future<void> _reloadQuietly() async {
    try {
      detail = await _repository.detail(id);
    } on ApiException {
      // Giữ bản đang hiện; lỗi gửi duyệt vẫn được báo.
    }
  }

  Future<bool> deletePhoto(int photoId) => _run('delete', () async {
    await _repository.deletePhoto(id, photoId);
    await _reload();
  });

  Future<bool> addVideo(UploadFile file) => _run('video', () async {
    final result = await _repository.addVideo(id, file);
    await _reload();
    if (result.added == 0) {
      throw ApiException(
        result.messages.isEmpty ? result.message : result.messages.join('\n'),
      );
    }
  });

  Future<bool> deleteVideo(int videoId) => _run('delete', () async {
    await _repository.deleteVideo(id, videoId);
    await _reload();
  });

  Future<bool> _run(String name, Future<void> Function() action) async {
    if (busy.isNotEmpty) return false;
    busy = name;
    error = '';
    fieldErrors = const {};
    _notify();
    var ok = false;
    try {
      await action();
      changed = true;
      ok = true;
    } on ApiException catch (e) {
      error = e.message;
      fieldErrors = e.fields;
      // Máy chủ khoá sửa ảnh (hết hạn, admin đã xử lý): tải lại để ẩn nút.
      if (e.status == 403 && editingPhotos) await _reloadQuietly();
    }
    busy = '';
    _watchLock();
    _notify();
    _watchAi();
    return ok;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _aiTimer?.cancel();
    _lockTimer?.cancel();
    super.dispose();
  }
}
