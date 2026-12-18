import 'dart:async';

import 'package:buildmap/core/device/push_token.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRegistrar implements FcmRegistrar {
  final controller = StreamController<String>.broadcast();
  int inits = 0;
  int registers = 0;
  bool isInitBroken = false;
  bool isRegisterBroken = false;

  /// Mã phát ra khi register(); null thì không phát (FCM không trả lời).
  String? answer = 'fid-1';

  @override
  Future<void> initialize() async {
    inits++;
    if (isInitBroken) throw Exception('no google-services');
  }

  @override
  Stream<String> get registrations => controller.stream;

  @override
  Future<void> register() async {
    registers++;
    if (isRegisterBroken) throw Exception('no Google Play');
    final value = answer;
    if (value != null) controller.add(value);
  }
}

FirebasePushTokenSource _source(
  _FakeRegistrar fake, {
  bool isSupported = true,
}) => FirebasePushTokenSource(
  registrar: fake,
  timeout: const Duration(milliseconds: 50),
  isSupported: isSupported,
);

void main() {
  test('ngoài Android (web, iOS): trả null, không gọi Firebase', () async {
    final fake = _FakeRegistrar();
    expect(await _source(fake, isSupported: false).read(), isNull);
    expect(fake.inits, 0);
  });

  test('khởi tạo một lần, đăng ký lấy mã, lần sau dùng lại mã', () async {
    final fake = _FakeRegistrar();
    final source = _source(fake);
    expect(await source.read(), 'fid-1');
    expect(await source.read(), 'fid-1');
    expect(fake.inits, 1);
    expect(fake.registers, 1);
  });

  test('mã đổi: lần đọc sau trả mã mới', () async {
    final fake = _FakeRegistrar();
    final source = _source(fake);
    expect(await source.read(), 'fid-1');
    fake.controller.add('fid-2');
    await Future<void>.delayed(Duration.zero);
    expect(await source.read(), 'fid-2');
  });

  test('máy không có Google Play: trả null, lần sau thử lại', () async {
    final fake = _FakeRegistrar()..isRegisterBroken = true;
    final source = _source(fake);
    expect(await source.read(), isNull);
    fake.isRegisterBroken = false;
    expect(await source.read(), 'fid-1');
  });

  test('thiếu cấu hình Firebase: trả null', () async {
    final fake = _FakeRegistrar()..isInitBroken = true;
    expect(await _source(fake).read(), isNull);
  });

  test('FCM không trả mã: hết giờ chờ thì trả null', () async {
    final fake = _FakeRegistrar()..answer = null;
    expect(await _source(fake).read(), isNull);
  });
}
