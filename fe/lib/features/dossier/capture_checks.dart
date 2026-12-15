import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:buildmap/features/dossier/photo_similarity.dart';
import 'package:buildmap/features/dossier/shot_model.dart';

/// Kiểm ảnh vừa chụp: so với ảnh đã chụp ngay trên máy, rồi nhờ máy chủ (AI) kiểm lần lượt từng ảnh.
/// Phần máy chủ chỉ để nhắc, không chặn chụp hay tải lên.
/// Máy chủ nhớ kết quả theo ảnh nên lúc nộp không phải đọc lại.
mixin CaptureChecks {
  final List<ShotModel> _waiting = [];
  final Map<ShotModel, String> _problems = Map.identity();
  ShotModel? _checking;

  DossierRepository get checkRepository;
  List<ShotModel> get shots;
  bool get uploading;

  /// Màn chụp đã đóng: thôi kiểm.
  bool get closed;
  void notifyChecks();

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

  /// "Ảnh 6 · AI đang kiểm tra…"; rỗng khi không kiểm ảnh nào.
  String get checkingLabel {
    final shot = _checking;
    final at = shot == null ? -1 : shots.indexOf(shot);
    return at < 0 ? '' : 'Ảnh ${at + 1} · AI đang kiểm tra…';
  }

  /// Lỗi của ảnh mới nhất, vd "Ảnh 6: Không có vị trí"; rỗng khi ảnh đạt hoặc chưa kiểm.
  String get checkProblem {
    if (shots.isEmpty) return '';
    final problem = _problems[shots.last] ?? '';
    return problem.isEmpty ? '' : 'Ảnh ${shots.length}: $problem';
  }

  /// Lỗi AI nhắc của [shot]; rỗng khi ảnh đạt hoặc chưa kiểm.
  String problemOf(ShotModel shot) => _problems[shot] ?? '';
  bool hasProblem(ShotModel shot) => problemOf(shot).isNotEmpty;

  void checkShot(ShotModel shot) {
    _waiting.add(shot);
    if (_checking == null) unawaited(_runChecks());
  }

  Future<void> _runChecks() async {
    while (_waiting.isNotEmpty && !uploading && !closed) {
      final shot = _waiting.removeAt(0);
      if (!shots.contains(shot)) continue;
      _checking = shot;
      notifyChecks();
      try {
        final problems = await checkRepository.checkPhoto(shot);
        _problems[shot] = problems.join('. ');
      } on ApiException {
        // Mạng yếu, máy chủ bận: bỏ qua, lúc nộp máy chủ vẫn kiểm lại.
      }
      _checking = null;
      notifyChecks();
    }
    // Đã bấm tải lên: máy chủ kiểm khi nộp, không gửi thêm.
    _waiting.clear();
  }
}
