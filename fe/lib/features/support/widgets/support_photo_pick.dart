import 'package:buildmap/core/network/api_client.dart';
import 'package:image_picker/image_picker.dart';

/// Chọn một ảnh để gửi trong chat; null khi người dùng huỷ.
typedef SupportPhotoPicker = Future<UploadFile?> Function();

/// Cạnh dài tối đa của ảnh gửi trong chat (máy chủ nhận tối đa 8 MB).
const double _maxSide = 1600;

/// Chọn ảnh từ thư viện, thu nhỏ và nén JPEG cho nhẹ.
Future<UploadFile?> pickSupportPhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: _maxSide,
    maxHeight: _maxSide,
    imageQuality: 85,
  );
  if (file == null) return null;
  return UploadFile(name: file.name, bytes: await file.readAsBytes());
}
