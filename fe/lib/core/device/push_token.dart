import 'dart:async';

import 'package:buildmap/core/session/app_usage_reporter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Phần gọi Firebase, tách ra để test thay bằng bản giả (test không gọi Firebase thật).
abstract interface class FcmRegistrar {
  Future<void> initialize();

  /// Mã máy (Firebase Installation ID) mỗi khi FCM đăng ký xong hoặc đổi mã.
  Stream<String> get registrations;

  Future<void> register();
}

class FirebaseFcmRegistrar implements FcmRegistrar {
  const FirebaseFcmRegistrar();

  /// Đọc cấu hình từ google-services.json (Android).
  @override
  Future<void> initialize() async {
    await Firebase.initializeApp();
  }

  @override
  Stream<String> get registrations => FirebaseMessaging.instance.onRegistered;

  @override
  Future<void> register() => FirebaseMessaging.instance.register();
}

/// Mã FCM của máy, để máy chủ gửi tin ngầm kiểm tra app còn cài không.
/// Chỉ Android; web, iOS chưa cấu hình Firebase nên trả null. Không xin quyền thông báo
/// (tin dữ liệu ngầm không hiện gì), không đăng ký xử lý tin nền (tin ping không cần xử lý).
/// Firebase khởi tạo lười ở lần đọc đầu, không làm chậm lúc mở app.
class FirebasePushTokenSource implements PushTokenSource {
  FirebasePushTokenSource({
    this._registrar = const FirebaseFcmRegistrar(),
    this._timeout = const Duration(seconds: 10),
    bool? isSupported,
  }) : _isSupported =
           isSupported ??
           (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  final FcmRegistrar _registrar;
  final Duration _timeout;
  final bool _isSupported;

  /// Nghe mã suốt đời app: mã đổi thì lần mở sau gửi mã mới.
  StreamSubscription<String>? _registrations;
  String? _token;
  Completer<String>? _waiting;

  @override
  Future<String?> read() async {
    if (!_isSupported) return null;
    try {
      if (_registrations == null) {
        await _registrar.initialize().timeout(_timeout);
        _registrations = _registrar.registrations.listen(
          _onRegistered,
          onError: _onRegistrationError,
        );
      }
      final token = _token;
      if (token != null) return token;
      final waiting = (_waiting ??= Completer<String>()).future;
      return await _registerAndWait(waiting).timeout(_timeout);
    } on Exception {
      // Máy không có Google Play (vd Huawei), mất mạng, hết giờ chờ, thiếu cấu hình Firebase:
      // không có mã thì máy chủ giữ mã cũ, app vẫn chạy bình thường; lần mở sau thử lại.
      return null;
    }
  }

  Future<String> _registerAndWait(Future<String> waiting) async {
    await _registrar.register();
    return waiting;
  }

  void _onRegistered(String token) {
    if (token.isEmpty) return;
    _token = token;
    final waiting = _waiting;
    _waiting = null;
    if (waiting != null && !waiting.isCompleted) waiting.complete(token);
  }

  /// Luồng mã báo lỗi: giữ mã đang có; lần đọc đang chờ sẽ hết giờ và trả null.
  void _onRegistrationError(Object error) {}
}
