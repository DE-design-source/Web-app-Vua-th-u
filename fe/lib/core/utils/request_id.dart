import 'dart:math' as math;

/// Mã ngẫu nhiên 32 ký tự hex cho một yêu cầu gửi lên máy chủ (gửi lại cùng mã thì máy chủ nhận ra là gửi lại).
String newRequestId() {
  final random = math.Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}
