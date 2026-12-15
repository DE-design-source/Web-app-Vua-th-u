import 'dart:typed_data';

import 'package:buildmap/core/storage/photo_share.dart';

/// Bảng chia sẻ giả: ghi lại các lần mở; [problem] là câu báo trả về.
class FakePhotoShare implements PhotoShare {
  FakePhotoShare({this.isSupported = true, this.problem = ''});

  @override
  final bool isSupported;
  final String problem;
  final List<List<String>> shared = [];

  @override
  Future<String> share(List<({String name, Uint8List bytes})> photos) async {
    shared.add([for (final p in photos) p.name]);
    return problem;
  }
}
