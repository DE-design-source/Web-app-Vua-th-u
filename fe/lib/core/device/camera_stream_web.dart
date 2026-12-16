import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:buildmap/core/device/camera_stream_state.dart';

/// Dò thẻ video của khung ngắm: luồng máy ảnh còn hình không. Thẻ video bị trình duyệt dừng thì cho chạy lại.
CameraStream cameraStreamState() {
  final doc = globalContext['document'];
  if (doc == null || !doc.isA<JSObject>()) return CameraStream.unknown;
  final list = (doc as JSObject).callMethod<JSObject>(
    'querySelectorAll'.toJS,
    'video'.toJS,
  );
  final n = (list['length'] as JSNumber?)?.toDartInt ?? 0;
  var found = false;
  var muted = false;
  for (var i = 0; i < n; i++) {
    final v = list.callMethod<JSObject?>('item'.toJS, i.toJS);
    final src = v?['srcObject'];
    if (v == null || src == null || !src.isA<JSObject>()) continue;
    final stream = src as JSObject;
    if (!stream.has('getVideoTracks')) continue;
    final tracks = stream
        .callMethod<JSArray<JSObject>>('getVideoTracks'.toJS)
        .toDart;
    if (tracks.isEmpty) continue;
    found = true;
    final t = tracks.first;
    if ((t['readyState'] as JSString?)?.toDart == 'ended') continue;
    if ((v['paused'] as JSBoolean?)?.toDart ?? false) {
      v.callMethod<JSAny?>('play'.toJS);
    }
    if ((t['muted'] as JSBoolean?)?.toDart ?? false) {
      muted = true;
      continue;
    }
    return CameraStream.live;
  }
  if (!found) return CameraStream.unknown;
  return muted ? CameraStream.muted : CameraStream.dead;
}
