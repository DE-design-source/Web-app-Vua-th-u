import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Thông báo đẩy người dùng bấm vào: phát `data.type` của tin (vd `support:12`).
abstract interface class PushTapSource {
  Stream<String> taps();
}

/// Không nhận thông báo (test, web, iOS).
class NoPushTapSource implements PushTapSource {
  const NoPushTapSource();

  @override
  Stream<String> taps() => const Stream.empty();
}

/// Android: bấm thông báo khi app đang tắt (tin mở app) hoặc đang chạy nền.
/// Không xin quyền thông báo: máy chưa cho phép thì không có gì để bấm, app vẫn tự báo trong app.
class FirebasePushTapSource implements PushTapSource {
  const FirebasePushTapSource();

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Stream<String> taps() async* {
    if (!_isSupported) return;
    final RemoteMessage? first;
    try {
      await Firebase.initializeApp();
      first = await FirebaseMessaging.instance.getInitialMessage();
    } on Exception {
      // Thiếu cấu hình Firebase, máy không có Google Play: bỏ qua, app vẫn tự báo trong app.
      return;
    }
    if (_type(first) case final type?) yield type;
    await for (final message in FirebaseMessaging.onMessageOpenedApp) {
      if (_type(message) case final type?) yield type;
    }
  }

  static String? _type(RemoteMessage? message) =>
      switch (message?.data['type']) {
        final String type when type.isNotEmpty => type,
        _ => null,
      };
}

/// `support:12` → 12; tin khác trả null.
int? supportThreadOfPush(String type) =>
    type.startsWith('support:') ? int.tryParse(type.substring(8)) : null;
