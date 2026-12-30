import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

/// Nén ảnh RGBA thành JPEG bằng canvas của trình duyệt (nhanh hơn nhiều lần nén bằng Dart,
/// không làm đứng màn hình); null khi trình duyệt không nén được: nơi gọi tự nén bằng Dart.
Future<Uint8List?> platformJpeg(
  Uint8List rgba,
  int width,
  int height,
  int quality,
) async {
  try {
    final document = globalContext['document']! as JSObject;
    final canvas = document.callMethod<JSObject>(
      'createElement'.toJS,
      'canvas'.toJS,
    );
    canvas['width'] = width.toJS;
    canvas['height'] = height.toJS;
    final context = canvas.callMethod<JSObject?>('getContext'.toJS, '2d'.toJS);
    if (context == null) return null;
    final pixels = Uint8ClampedList.view(
      rgba.buffer,
      rgba.offsetInBytes,
      width * height * 4,
    );
    final imageData = (globalContext['ImageData']! as JSFunction)
        .callAsConstructor<JSObject>(pixels.toJS, width.toJS, height.toJS);
    context.callMethod<JSAny?>('putImageData'.toJS, imageData, 0.toJS, 0.toJS);
    final done = Completer<JSObject?>();
    canvas.callMethod<JSAny?>(
      'toBlob'.toJS,
      ((JSObject? blob) => done.complete(blob)).toJS,
      'image/jpeg'.toJS,
      (quality / 100).toJS,
    );
    final blob = await done.future;
    if (blob == null) return null;
    final buffer = await blob
        .callMethod<JSPromise<JSArrayBuffer>>('arrayBuffer'.toJS)
        .toDart;
    canvas['width'] = 0.toJS;
    return buffer.toDart.asUint8List();
  } on Object {
    return null;
  }
}
