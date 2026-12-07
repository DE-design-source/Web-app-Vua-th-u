import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/storage/session_store.dart';
import 'package:flutter/foundation.dart';

enum SessionStatus { starting, failed, signedOut, signedIn }

/// Phiên đăng nhập của toàn app: token, người dùng, cấu hình.
class SessionController extends ChangeNotifier {
  SessionController({
    required this._api,
    required this._repository,
    required this._store,
  }) {
    _api.onUnauthorized = () => signOut(expired: true);
  }

  final ApiClient _api;
  final SessionRepository _repository;
  final SessionStore _store;

  SessionStatus status = SessionStatus.starting;
  String error = '';
  String notice = '';
  String lastPhone = '';

  /// Vai trò đã đăng nhập lần trước, để màn đăng nhập chọn sẵn; null khi chưa có.
  UserRole? lastRole;
  MeModel? me;
  AppConfigModel? config;

  /// Vai trò của người đang đăng nhập; null khi chưa đăng nhập.
  UserRole? get role => me?.user.role;

  /// Chưa đăng nhập: vẫn dùng app ở chế độ khách.
  bool get isGuest => status == SessionStatus.signedOut;

  Future<void> start() async {
    status = SessionStatus.starting;
    notifyListeners();
    try {
      lastPhone = await _store.readLastPhone();
      lastRole = _known(await _store.readRole());
      _api.token = await _store.readToken();
      config = await _repository.config();
      if (_api.token != null) me = await _repository.me();
      status = me == null ? SessionStatus.signedOut : SessionStatus.signedIn;
    } on ApiException catch (e) {
      if (e.isUnauthorized) return;
      error = e.message;
      status = SessionStatus.failed;
    }
    notifyListeners();
  }

  Future<void> signIn(String token, String phone) async {
    _api.token = token;
    try {
      me = await _repository.me();
    } on ApiException {
      _api.token = null;
      rethrow;
    }
    await _store.writeToken(token);
    await _store.writeLastPhone(phone);
    lastPhone = phone;
    final signedRole = me?.user.role;
    if (signedRole != null && signedRole != UserRole.other) {
      await _store.writeRole(signedRole.api);
      lastRole = signedRole;
    }
    notice = '';
    status = SessionStatus.signedIn;
    notifyListeners();
  }

  Future<void> refresh() async {
    me = await _repository.me();
    notifyListeners();
  }

  void updateMe(MeModel value) {
    me = value;
    notifyListeners();
  }

  Future<void> signOut({bool expired = false}) async {
    _api.token = null;
    me = null;
    notice = expired ? 'Phiên đăng nhập đã hết hạn, đăng nhập lại nhé.' : '';
    status = SessionStatus.signedOut;
    notifyListeners();
    await _store.writeToken(null);
  }

  static UserRole? _known(String value) => switch (UserRole.fromApi(value)) {
    UserRole.other => null,
    final role => role,
  };
}
