import 'dart:async';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/appraisal/appraisal_model.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:flutter/foundation.dart';

/// Trang chấm một công trình: thông tin, ảnh và phiếu của mình (sửa rồi lưu).
class AppraisalDetailController extends ChangeNotifier {
  AppraisalDetailController(this._repository, this.id);

  final AppraisalRepository _repository;
  final int id;
  bool _disposed = false;

  bool loading = true;
  bool saving = false;
  bool notFound = false;
  String loadError = '';

  /// Lỗi khi lưu; hiện ở thanh dưới.
  String error = '';
  AppraisalProjectDetailModel? project;
  AppraisalModel? appraisal;

  /// Đã lưu phiếu ít nhất một lần trong lượt mở trang: danh sách gắn nhãn "Đã chấm".
  bool saved = false;

  Map<String, int> _scores = const {};
  String _note = '';

  Map<String, int> get scores => _scores;
  String get note => _note;

  /// Điểm theo thang trung bình (slide Mai 18/12/2026, vd "3,2/4"): trung bình sao các tiêu chí đã chấm.
  String get score {
    final rated = _scores.values.where((v) => v > 0).toList();
    final mean = rated.isEmpty
        ? 0.0
        : rated.fold(0, (sum, v) => sum + v) / rated.length;
    final rounded = (mean * 10).round();
    final text = rounded % 10 == 0
        ? '${rounded ~/ 10}'
        : '${rounded ~/ 10},${rounded % 10}';
    return '$text/${appraisal?.maxStars ?? 0}';
  }

  /// Phiếu khác bản trên máy chủ: thoát phải hỏi lại.
  bool get isDirty {
    final a = appraisal;
    if (a == null) return false;
    return _note.trim() != a.note.trim() || !mapEquals(_scores, a.scores);
  }

  bool get isEmpty => _scores.isEmpty && _note.trim().isEmpty;

  /// Phiếu đã lưu trên máy chủ và chưa sửa gì thêm: nút lưu đổi xanh lá "Đã lưu thẩm định" (góp ý 18/12/2026).
  bool get isSaved {
    final a = appraisal;
    return a != null && a.isSaved && !isDirty;
  }

  Future<void> load() async {
    loading = true;
    loadError = '';
    notFound = false;
    _notify();
    try {
      final (detail, sheet) = await (
        _repository.project(id),
        _repository.appraisal(id),
      ).wait;
      project = detail;
      _apply(sheet);
    } on ParallelWaitError<
      (AppraisalProjectDetailModel?, AppraisalModel?),
      (AsyncError?, AsyncError?)
    > catch (e) {
      final failure = e.errors.$1?.error ?? e.errors.$2?.error;
      if (failure is! ApiException) rethrow;
      notFound = failure.status == 404;
      loadError = failure.message;
    }
    loading = false;
    _notify();
  }

  /// Chụp ảnh thẩm định xong: chỉ tải lại ảnh, giữ điểm và ghi chú đang sửa; trả về lỗi, rỗng khi được.
  Future<String> reloadPhotos() async {
    try {
      project = await _repository.project(id);
      _notify();
      return '';
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Chỉ tải phiếu (khung thẩm định trên trang hồ sơ, đã có thông tin công trình).
  Future<void> loadAppraisal() async {
    loading = true;
    loadError = '';
    notFound = false;
    _notify();
    try {
      _apply(await _repository.appraisal(id));
    } on ApiException catch (e) {
      notFound = e.status == 404;
      loadError = e.message;
    }
    loading = false;
    _notify();
  }

  /// Bấm sao [star] của tiêu chí [key]; bấm lại đúng sao đang chọn là bỏ chấm.
  void rate(String key, int star) {
    if (saving) return;
    final next = {..._scores};
    if (next[key] == star) {
      next.remove(key);
    } else {
      next[key] = star;
    }
    _scores = next;
    error = '';
    _notify();
  }

  void setNote(String text) {
    _note = text;
    if (error.isNotEmpty) {
      error = '';
      _notify();
    }
  }

  /// Lưu phiếu; trả câu báo của máy chủ khi xong, null khi lỗi (xem [error]).
  Future<String?> save() async {
    final a = appraisal;
    if (a == null || saving) return null;
    if (isEmpty) {
      error = 'Chấm sao ít nhất 1 tiêu chí hoặc ghi chú rồi lưu nhé.';
      _notify();
      return null;
    }
    saving = true;
    error = '';
    _notify();
    String? message;
    try {
      final result = await _repository.save(
        id,
        scores: {for (final c in a.criteria) c.key: _scores[c.key] ?? 0},
        note: _note.trim(),
      );
      _apply(result.appraisal);
      saved = true;
      message = result.message;
    } on ApiException catch (e) {
      error = e.message;
    }
    saving = false;
    _notify();
    return message;
  }

  void _apply(AppraisalModel sheet) {
    appraisal = sheet;
    _scores = {...sheet.scores};
    _note = sheet.note;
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
