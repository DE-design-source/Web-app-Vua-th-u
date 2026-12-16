import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:buildmap/core/device/voice_clip.dart';

/// Ghi âm bằng MediaRecorder của trình duyệt (webm/opus, Safari: mp4).
VoiceRecorder platformVoiceRecorder() => _WebVoiceRecorder();

class _WebVoiceRecorder implements VoiceRecorder {
  JSObject? _stream;
  JSObject? _recorder;
  final List<JSAny> _chunks = [];

  @override
  Future<void> start() async {
    await cancel();
    final devices = globalContext['navigator'];
    final media = devices.isA<JSObject>()
        ? (devices as JSObject)['mediaDevices']
        : null;
    final ctor = globalContext['MediaRecorder'];
    if (media == null || !media.isA<JSObject>() || ctor == null) {
      throw const VoiceRecorderException(VoiceFailure.unsupported);
    }
    final JSObject stream;
    try {
      stream = await (media as JSObject)
          .callMethod<JSPromise<JSObject>>(
            'getUserMedia'.toJS,
            {'audio': true}.jsify(),
          )
          .toDart;
    } on Object catch (e) {
      final name = e.isA<JSObject>() ? (e as JSObject)['name'] : null;
      final denied =
          name.isA<JSString>() &&
          {
            'NotAllowedError',
            'SecurityError',
          }.contains((name as JSString).toDart);
      throw VoiceRecorderException(
        denied ? VoiceFailure.denied : VoiceFailure.unsupported,
      );
    }
    final ctorFn = ctor as JSFunction;
    const opus = 'audio/webm;codecs=opus';
    final supported =
        ctorFn.has('isTypeSupported') &&
        (ctorFn.callMethod<JSBoolean>(
          'isTypeSupported'.toJS,
          opus.toJS,
        )).toDart;
    final recorder = ctorFn.callAsConstructor<JSObject>(
      stream,
      {'audioBitsPerSecond': 32000, if (supported) 'mimeType': opus}.jsify(),
    );
    _chunks.clear();
    recorder['ondataavailable'] = ((JSObject e) {
      final data = e['data'];
      if (data != null &&
          ((data as JSObject)['size'] as JSNumber).toDartInt > 0) {
        _chunks.add(data);
      }
    }).toJS;
    recorder.callMethod<JSAny?>('start'.toJS, 1000.toJS);
    _stream = stream;
    _recorder = recorder;
  }

  @override
  Future<VoiceClip> stop() async {
    final recorder = _recorder;
    if (recorder == null) {
      throw const VoiceRecorderException(VoiceFailure.failed);
    }
    final done = Completer<void>();
    recorder['onstop'] = (() => done.complete()).toJS;
    recorder.callMethod<JSAny?>('stop'.toJS);
    await done.future;
    final mime = ((recorder['mimeType'] as JSString?)?.toDart ?? '')
        .split(';')
        .first;
    final type = mime.isEmpty ? 'audio/webm' : mime;
    _release();
    if (_chunks.isEmpty) {
      throw const VoiceRecorderException(VoiceFailure.failed);
    }
    final blob = (globalContext['Blob'] as JSFunction)
        .callAsConstructor<JSObject>(_chunks.toJS, {'type': type}.jsify());
    _chunks.clear();
    final buffer = await blob
        .callMethod<JSPromise<JSArrayBuffer>>('arrayBuffer'.toJS)
        .toDart;
    return VoiceClip(buffer.toDart.asUint8List(), type);
  }

  @override
  Future<void> cancel() async {
    final recorder = _recorder;
    if (recorder != null &&
        (recorder['state'] as JSString?)?.toDart == 'recording') {
      recorder['onstop'] = null;
      recorder.callMethod<JSAny?>('stop'.toJS);
    }
    _chunks.clear();
    _release();
  }

  void _release() {
    final stream = _stream;
    if (stream != null) {
      for (final t
          in stream.callMethod<JSArray<JSObject>>('getTracks'.toJS).toDart) {
        t.callMethod<JSAny?>('stop'.toJS);
      }
    }
    _stream = null;
    _recorder = null;
  }
}
