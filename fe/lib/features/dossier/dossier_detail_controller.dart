import 'dart:async';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_photo_lock.dart';
import 'package:buildmap/features/dossier/dossier_price_model.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:flutter/foundation.dart';

class DossierDetailController extends ChangeNotifier with DossierPhotoLock {
  DossierDetailController(
    this._repository,
    this.id, {
    this.aiPollEvery = const Duration(seconds: 4),
    this.aiWait = minAiWait,
    DateTime Function()? clock,
    this.ensureSignedIn,
  }) : _clock = clock ?? DateTime.now;

  static const String signInAgainMessage =
      'Phiên đăng nhập đã hết hạn. Đăng nhập lại để gửi tiếp, thông tin vừa nhập vẫn còn.';

  /// Hết phiên khi đang ở trang: mời đăng nhập lại trước mỗi thao tác ghi; false là dừng.
  final Future<bool> Function()? ensureSignedIn;

  static const String reloadLaterNotice =
      'Đã xong, chưa tải lại được, kéo xuống để làm mới.';

  /// Chờ AI đọc ảnh ít nhất chừng này; máy chủ cho chờ lâu hơn (`ai_wait` ở `/config`) thì chờ theo máy chủ.
  static const Duration minAiWait = Duration(minutes: 3);

  /// Số lần hỏi lại tối đa khi AI đang đọc ảnh.
  int get maxAiPolls =>
      (aiWait < minAiWait ? minAiWait : aiWait).inMilliseconds ~/
      aiPollEvery.inMilliseconds.clamp(1, 1 << 31);

  final DossierRepository _repository;
  final int id;
  final Duration aiPollEvery;
  final Duration aiWait;
  final DateTime Function() _clock;
  bool _disposed = false;
  Timer? _aiTimer;
  int _aiPolls = 0;

  /// Gọi khi hồ sơ được tải lại (tự hỏi lại, kéo làm mới, xoá ảnh...) mà AI đã đọc xong:
  /// bản trước, bản mới.
  void Function(DossierDetailModel before, DossierDetailModel after)? onAiDone;

  @override
  DossierDetailModel? detail;
  bool loading = true;
  String loadError = '';

  /// Máy chủ báo 404: hồ sơ đã xoá hoặc không thuộc tài khoản này.
  bool notFound = false;

  /// Việc đang chạy: save, submit, video, delete; rỗng là rảnh.
  String busy = '';
  String error = '';

  /// Thao tác xong mà tải lại hồ sơ lỗi: [reloadLaterNotice]; rỗng là không.
  String notice = '';
  Map<String, String> fieldErrors = const {};

  /// Đã thay đổi gì để trang danh sách cần tải lại.
  bool changed = false;

  Map<String, String> get photoHeaders => _repository.photoHeaders;
  String photoUrl(int photoId, {bool card = false}) =>
      _repository.photoUrl(photoId, card: card);
  Uri videoUri(String path) => _repository.videoUri(path);
  Future<DossierPriceModel> price() => _repository.price(id);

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
    watchPhotoLock();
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
      watchPhotoLock();
      _notify();
    } on ApiException {
      // Mạng chập chờn: thử lại ở lượt sau, giữ dữ liệu đang hiện.
    }
    _watchAi();
  }

  Future<bool> save(DossierFields fields) => _run(
    'save',
    () async =>
        detail = await _repository.save(id, fields, base: detail?.fields),
  );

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
      detail = await _repository.submit(id, fields, base: detail?.fields);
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
    await _reloadAfterWrite();
  });

  Future<bool> addVideo(UploadFile file) => _run('video', () async {
    final result = await _repository.addVideo(id, file);
    if (result.added > 0) return _reloadAfterWrite();
    await _reloadQuietly();
    throw ApiException(
      result.messages.isEmpty ? result.message : result.messages.join('\n'),
    );
  });

  Future<bool> deleteVideo(int videoId) => _run('delete', () async {
    await _repository.deleteVideo(id, videoId);
    await _reloadAfterWrite();
  });

  /// Máy chủ đã ghi: tải lại lỗi thì báo bằng mã [dossierReloadFailed], không phải ghi hỏng.
  Future<void> _reloadAfterWrite() async {
    try {
      await _reload();
    } on ApiException catch (e) {
      throw ApiException(
        e.message,
        code: dossierReloadFailed,
        status: e.status,
      );
    }
  }

  Future<bool> _run(String name, Future<void> Function() action) async {
    if (busy.isNotEmpty) return false;
    busy = name;
    error = '';
    notice = '';
    fieldErrors = const {};
    _notify();
    var ok = false;
    final signIn = ensureSignedIn;
    if (signIn != null && !await signIn()) {
      busy = '';
      error = signInAgainMessage;
      _notify();
      return false;
    }
    try {
      await action();
      changed = true;
      ok = true;
    } on ApiException catch (e) {
      if (e.code == dossierReloadFailed) {
        // Ghi đã xong: báo thành công, chỉ nhắc nhẹ kéo xuống làm mới.
        changed = ok = true;
        notice = reloadLaterNotice;
      } else {
        error = e.message;
        fieldErrors = e.fields;
        // Máy chủ khoá sửa ảnh (hết hạn, admin đã xử lý): tải lại để ẩn nút.
        if (e.status == 403 && editingPhotos) await _reloadQuietly();
      }
    }
    busy = '';
    watchPhotoLock();
    _notify();
    _watchAi();
    return ok;
  }

  @override
  DateTime now() => _clock();

  @override
  bool get closed => _disposed;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _aiTimer?.cancel();
    cancelPhotoLock();
    super.dispose();
  }
}
