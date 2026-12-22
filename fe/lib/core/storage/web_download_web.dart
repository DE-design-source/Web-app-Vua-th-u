import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('navigator.userAgent')
external String get _userAgent;

@JS('document')
external _Document get _document;

extension type _Document._(JSObject _) implements JSObject {
  external _Anchor createElement(String tag);
  external _Node get body;
}

extension type _Node._(JSObject _) implements JSObject {
  external void appendChild(JSObject child);
  external void removeChild(JSObject child);
}

extension type _Anchor._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external void click();
}

extension type _BlobOptions._(JSObject _) implements JSObject {
  external factory _BlobOptions({String type});
}

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts, _BlobOptions options);
}

@JS('URL.createObjectURL')
external String _createObjectUrl(_Blob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(String url);

/// Chrome trên Android tải tệp không hỏi, ảnh vào thư mục Download và hiện trong thư viện ảnh.
/// iPhone (Safari) hỏi "Tải xuống?" mỗi lần và ảnh vào app Tệp: không tự tải.
bool get canAutoDownload => _userAgent.contains('Android');

/// Tải ảnh [bytes] về máy với tên [name].jpg.
Future<void> downloadImage(Uint8List bytes, String name) async {
  final url = _createObjectUrl(
    _Blob([bytes.toJS].toJS, _BlobOptions(type: 'image/jpeg')),
  );
  final a = _document.createElement('a')
    ..href = url
    ..download = '$name.jpg';
  _document.body.appendChild(a);
  a.click();
  _document.body.removeChild(a);
  // Trình duyệt đọc xong blob mới được thu hồi đường dẫn.
  unawaited(
    Future<void>.delayed(
      const Duration(seconds: 30),
      () => _revokeObjectUrl(url),
    ),
  );
}
