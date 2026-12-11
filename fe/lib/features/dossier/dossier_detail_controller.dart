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
    this.aiPollEvery = const Duration(seconds: 3),
  });

  /// Hỏi lại tối đa chừng này lần (khoảng 3 phút) khi AI đang đọc ảnh.
  static const int maxAiPolls = 60;

  final DossierRepository _repository;
  final int id;
  final Duration aiPollEvery;
  bool _disposed = false;
  Timer? _aiTimer;
  int _aiPolls = 0;

  /// Gọi khi AI vừa đọc xong và hồ sơ đã tải lại: bản trước, bản mới.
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

  Future<void> load() async {
    loading = detail == null;
    loadError = '';
    _notify();
    try {
      detail = await _repository.detail(id);
      notFound = false;
    } on ApiException catch (e) {
      loadError = e.message;
      notFound = e.status == 404;
    }
    loading = false;
    _notify();
    _watchAi();
  }

  /// AI đọc ảnh chạy nền trên máy chủ: hỏi lại tới khi đọc xong để hiện kết quả.
  void _watchAi() {
    _aiTimer?.cancel();
    if (_disposed || detail?.dossier.aiReading != true) return;
    if (_aiPolls >= maxAiPolls) return;
    _aiTimer = Timer(aiPollEvery, () => unawaited(_pollAi()));
  }

  /// Như app cũ: hỏi nhẹ `/houses/{id}/state`, AI xong mới tải lại cả hồ sơ.
  Future<void> _pollAi() async {
    _aiPolls++;
    final before = detail;
    try {
      final reading = await _repository.aiReading(id);
      if (_disposed) return;
      if (!reading && busy.isEmpty) {
        final next = await _repository.detail(id);
        if (_disposed || busy.isNotEmpty) return _watchAi();
        detail = next;
        _notify();
        if (before != null && !next.dossier.aiReading) {
          onAiDone?.call(before, next);
        }
      }
    } on ApiException {
      // Mạng chập chờn: thử lại ở lượt sau, giữ dữ liệu đang hiện.
    }
    _watchAi();
  }

  Future<bool> save(DossierFields fields) =>
      _run('save', () async => detail = await _repository.save(id, fields));

  /// Chưa đủ điều kiện gửi (`not_submitted`) thì máy chủ vẫn đã lưu thông tin:
  /// tải lại hồ sơ để số mục còn thiếu và bản đã lưu đúng rồi mới báo lỗi.
  Future<bool> submit(DossierFields fields) => _run('submit', () async {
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
    detail = await _repository.detail(id);
  });

  Future<bool> addVideo(UploadFile file) => _run('video', () async {
    final result = await _repository.addVideo(id, file);
    detail = await _repository.detail(id);
    if (result.added == 0) {
      throw ApiException(
        result.messages.isEmpty ? result.message : result.messages.join('\n'),
      );
    }
  });

  Future<bool> deleteVideo(int videoId) => _run('delete', () async {
    await _repository.deleteVideo(id, videoId);
    detail = await _repository.detail(id);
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
    }
    busy = '';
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
    super.dispose();
  }
}
