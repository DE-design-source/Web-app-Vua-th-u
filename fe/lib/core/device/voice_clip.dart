import 'dart:typed_data';

/// Một đoạn ghi âm: nội dung và kiểu (vd `audio/aac`, `audio/webm`).
class VoiceClip {
  const VoiceClip(this.bytes, this.mime);

  final Uint8List bytes;
  final String mime;
}

enum VoiceFailure {
  /// Người dùng không cho dùng micro.
  denied,

  /// Máy hoặc trình duyệt không ghi âm được.
  unsupported,

  /// Micro lỗi giữa chừng, đoạn ghi quá ngắn.
  failed,
}

class VoiceRecorderException implements Exception {
  const VoiceRecorderException(this.failure);

  final VoiceFailure failure;

  @override
  String toString() => 'VoiceRecorderException(${failure.name})';
}

/// Ghi âm từ micro. [start] xin quyền khi cần; lỗi ném [VoiceRecorderException].
abstract interface class VoiceRecorder {
  Future<void> start();

  /// Dừng và trả đoạn vừa ghi.
  Future<VoiceClip> stop();

  /// Bỏ đoạn đang ghi (nếu có).
  Future<void> cancel();
}
