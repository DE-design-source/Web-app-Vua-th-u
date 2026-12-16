import 'package:buildmap/core/device/voice_clip.dart';
import 'package:flutter/services.dart';

/// Ghi âm bằng mã nền tảng (Android MediaRecorder, iOS AVAudioRecorder).
VoiceRecorder platformVoiceRecorder() => const _ChannelVoiceRecorder();

class _ChannelVoiceRecorder implements VoiceRecorder {
  const _ChannelVoiceRecorder();

  static const MethodChannel _channel = MethodChannel(
    'vn.dezon.buildmap/voice',
  );

  @override
  Future<void> start() => _call(() => _channel.invokeMethod<void>('start'));

  @override
  Future<VoiceClip> stop() async {
    final result = await _call(
      () => _channel.invokeMapMethod<String, Object?>('stop'),
    );
    if (result case {'bytes': final Uint8List bytes, 'mime': final String mime}
        when bytes.isNotEmpty) {
      return VoiceClip(bytes, mime);
    }
    throw const VoiceRecorderException(VoiceFailure.failed);
  }

  @override
  Future<void> cancel() => _call(() => _channel.invokeMethod<void>('cancel'));

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on MissingPluginException {
      throw const VoiceRecorderException(VoiceFailure.unsupported);
    } on PlatformException catch (e) {
      throw VoiceRecorderException(switch (e.code) {
        'denied' => VoiceFailure.denied,
        'unsupported' => VoiceFailure.unsupported,
        _ => VoiceFailure.failed,
      });
    }
  }
}
