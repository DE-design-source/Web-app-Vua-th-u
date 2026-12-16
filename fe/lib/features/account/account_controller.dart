import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/storage/capture_settings_store.dart';
import 'package:buildmap/core/utils/validators.dart';
import 'package:buildmap/features/account/account_repository.dart';
import 'package:flutter/foundation.dart';

class AccountController extends ChangeNotifier {
  AccountController(
    this._repository,
    this._session, {
    this.settings,
    this.canSaveToDevice = false,
    this.ensureSignedIn,
  });

  static const String signInAgainMessage =
      'Phiên đăng nhập đã hết hạn. Đăng nhập lại để lưu, thông tin vừa nhập vẫn còn.';

  /// Hết phiên khi đang ở trang: mời đăng nhập lại trước khi lưu; false là dừng.
  final Future<bool> Function()? ensureSignedIn;

  final AccountRepository _repository;
  final SessionController _session;

  /// Cài đặt máy ảnh trên máy; null thì không hiện "Lưu ảnh vào máy".
  final CaptureSettingsStore? settings;

  /// false trên web: không có thư viện ảnh để lưu.
  final bool canSaveToDevice;

  /// "Lưu ảnh vào máy": ảnh chụp lưu ngay vào thư viện ảnh. Mặc định bật.
  bool saveToDevice = true;
  bool _disposed = false;

  bool busy = false;
  String error = '';
  Map<String, String> fields = const {};

  /// Lấy lại tiền, ngân hàng từ máy chủ; lỗi mạng thì giữ bản đang có.
  Future<void> refresh() async {
    try {
      await _session.refresh();
    } on ApiException {
      return;
    }
  }

  Future<void> loadSettings() async {
    final store = settings;
    if (store == null || !canSaveToDevice) return;
    saveToDevice = await store.readSaveToDevice();
    _notify();
  }

  /// false khi máy không lưu được: công tắc trở lại như cũ.
  Future<bool> setSaveToDevice(bool on) async {
    final store = settings;
    if (store == null) return false;
    saveToDevice = on;
    _notify();
    try {
      await store.writeSaveToDevice(on);
      return true;
    } on Exception {
      saveToDevice = !on;
      return false;
    } finally {
      _notify();
    }
  }

  Future<bool> saveBank({
    required String name,
    required String number,
    required String owner,
  }) async {
    final invalid = <String, String>{
      'bankName': ?validateRequired(name, 'ngân hàng'),
      'bankNumber': ?validateBankNumber(number),
      'bankOwner': ?validateRequired(owner, 'tên chủ tài khoản'),
    };
    if (invalid.isNotEmpty) {
      _set(fields: invalid);
      return false;
    }
    final signIn = ensureSignedIn;
    if (signIn != null) {
      if (busy) return false;
      _set(busy: true);
      final again = await signIn();
      _set(error: again ? '' : signInAgainMessage);
      if (!again) return false;
    }
    return _run(
      () async => _session.updateMe(
        await _repository.saveBank(name: name, number: number, owner: owner),
      ),
    );
  }

  /// Xoá xong: về chế độ khách, báo câu của máy chủ, quên SĐT đã xoá.
  Future<bool> deleteAccount() => _run(() async {
    final message = await _repository.deleteAccount();
    await _session.signOut(
      notice: message.isEmpty ? SessionController.deletedNotice : message,
      forget: true,
    );
  });

  Future<bool> _run(Future<void> Function() action) async {
    if (busy) return false;
    _set(busy: true);
    try {
      await action();
      _set();
      return true;
    } on ApiException catch (e) {
      _set(error: e.fields.isEmpty ? e.message : '', fields: e.fields);
      return false;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _set({
    bool busy = false,
    String error = '',
    Map<String, String> fields = const {},
  }) {
    if (_disposed) return;
    this.busy = busy;
    this.error = error;
    this.fields = fields;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
