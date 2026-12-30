import 'dart:typed_data';
import 'dart:ui';

import 'package:buildmap/core/storage/photo_share.dart';

/// Bảng chia sẻ giả: ghi lại các lần mở; [problem] là câu báo trả về.
class FakePhotoShare implements PhotoShare {
  FakePhotoShare({this.isSupported = true, this.problem = ''});

  @override
  final bool isSupported;
  final String problem;
  final List<List<String>> shared = [];
  final List<Rect?> origins = [];

  @override
  Future<String> share(
    List<({String name, Uint8List bytes})> photos, {
    Rect? origin,
  }) async {
    origins.add(origin);
    shared.add([for (final p in photos) p.name]);
    return problem;
  }
}
