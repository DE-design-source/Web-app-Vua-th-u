import 'dart:async';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/photo_check_repository.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter/foundation.dart';

enum PhotoCheckState { pending, ok, bad, failed }

/// Kết quả kiểm của 1 ảnh và câu hiện trên ô ảnh.
class PhotoCheck {
  const PhotoCheck(this.state, this.text);

  final PhotoCheckState state;
  final String text;
}

/// AI kiểm từng ảnh ngay lúc vừa chụp, lần lượt từng ảnh (mạng yếu: ảnh đầu có kết quả sớm).
/// Bấm tải lên: [stop] bỏ các ảnh chưa kiểm (máy chủ kiểm lúc nộp).
class PhotoChecks extends ChangeNotifier {
  PhotoChecks(this._repository);

  static const String waiting = 'Chờ kiểm…';

  final PhotoCheckRepository _repository;
  final Map<String, PhotoCheck> _checks = {};
  final List<ShotModel> _queue = [];
  bool _running = false;
  bool _disposed = false;

  /// Kết quả theo tên ảnh; null khi ảnh không được kiểm (ảnh chọn từ máy).
  PhotoCheck? operator [](String name) => _checks[name];

  void _put(String name, PhotoCheck check) {
    if (_disposed) return;
    _checks[name] = check;
    notifyListeners();
  }

  void run(ShotModel shot) {
    _put(shot.name, const PhotoCheck(PhotoCheckState.pending, waiting));
    _queue.add(shot);
    unawaited(_pump());
  }

  Future<void> _pump() async {
    if (_running) return;
    _running = true;
    while (_queue.isNotEmpty && !_disposed) {
      await _check(_queue.removeAt(0));
    }
    _running = false;
  }

  Future<void> _check(ShotModel shot) async {
    if (_checks[shot.name]?.text != waiting) return;
    _put(
      shot.name,
      const PhotoCheck(PhotoCheckState.pending, 'AI đang kiểm tra…'),
    );
    try {
      final result = await _repository.check(shot);
      _put(
        shot.name,
        result.problems.isNotEmpty
            ? PhotoCheck(PhotoCheckState.bad, result.problems.join(' · '))
            : PhotoCheck(
                PhotoCheckState.ok,
                result.ai ? 'Đạt' : 'Đạt, AI xem lại khi tải lên',
              ),
      );
    } on ApiException {
      _put(
        shot.name,
        const PhotoCheck(
          PhotoCheckState.failed,
          'Chưa kiểm được, sẽ kiểm khi tải lên',
        ),
      );
    }
  }

  /// Ảnh vừa bỏ: không kiểm nữa.
  void forget(String name) {
    _queue.removeWhere((s) => s.name == name);
    _checks.remove(name);
  }

  /// Bấm tải lên: bỏ các ảnh chưa kiểm (dồn mạng cho lượt tải lên).
  void stop() {
    _queue.clear();
    for (final e in _checks.entries.toList()) {
      if (e.value.text == waiting) {
        _put(
          e.key,
          const PhotoCheck(PhotoCheckState.failed, 'Kiểm khi tải lên'),
        );
      }
    }
  }

  /// "4 đạt · 1 chưa đạt · 1 đang kiểm" cho các ảnh đang chờ tải lên.
  String tally(Iterable<String> names) {
    int count(PhotoCheckState s) =>
        names.where((n) => _checks[n]?.state == s).length;
    final ok = count(PhotoCheckState.ok);
    final bad = count(PhotoCheckState.bad);
    final pending = count(PhotoCheckState.pending);
    return [
      if (ok > 0) '$ok đạt',
      if (bad > 0) '$bad chưa đạt',
      if (pending > 0) '$pending đang kiểm',
    ].join(' · ');
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
