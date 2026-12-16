import 'dart:async';

import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:flutter/foundation.dart';

/// "Sửa ảnh" hồ sơ vừa gửi: còn hạn thì thêm / xoá ảnh được, hết hạn thì tự khoá.
mixin DossierPhotoLock on ChangeNotifier {
  DossierDetailModel? get detail;
  DateTime now();
  bool get closed;

  Timer? _lockTimer;

  /// Hạn sửa ảnh mà hẹn giờ khoá đã chạy (giờ máy có thể chậm hơn hẹn giờ).
  DateTime? _lockedAt;

  /// CTV đã bấm "Sửa ảnh" trên hồ sơ vừa gửi.
  bool editingPhotos = false;

  /// Hết hạn sửa ảnh khi đang sửa (trang báo cho người dùng).
  VoidCallback? onPhotoEditLocked;

  /// Hồ sơ đã gửi còn sửa ảnh được tới lúc này (theo giờ máy; máy chủ vẫn
  /// kiểm lại mỗi lần thêm / xoá); null là không có hoặc đã khoá.
  DateTime? get photoEditUntil {
    final until = detail?.editUntil;
    if (until == null || until == _lockedAt || !now().isBefore(until)) {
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
    _notifyLock();
    return editingPhotos;
  }

  void stopPhotoEdit() {
    editingPhotos = false;
    _notifyLock();
  }

  /// Hẹn giờ khoá sửa ảnh đúng lúc hết hạn để nút "Sửa ảnh" tự ẩn.
  void watchPhotoLock() {
    _lockTimer?.cancel();
    final until = photoEditUntil;
    if (closed || until == null) {
      editingPhotos = false;
      return;
    }
    _lockTimer = Timer(until.difference(now()), () {
      final wasEditing = editingPhotos;
      _lockedAt = until;
      editingPhotos = false;
      _notifyLock();
      if (wasEditing && !closed) onPhotoEditLocked?.call();
    });
  }

  void cancelPhotoLock() => _lockTimer?.cancel();

  void _notifyLock() {
    if (!closed) notifyListeners();
  }
}
