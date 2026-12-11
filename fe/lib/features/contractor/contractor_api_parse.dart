import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/utils/json_reader.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';

String _text(Object? value) => value is String ? value : '';

/// `{profile, message}` của các API lưu hồ sơ, logo.
NtSaved<NtProfile> ntSavedProfile(ApiResult result) {
  final body = result.map;
  return NtSaved(
    NtProfile.fromJson(body.object('profile')),
    _text(body['message']),
  );
}

/// `{project, message}` của các API tạo, sửa dự án.
NtSaved<NtProject> ntSavedProject(ApiResult result) {
  final body = result.map;
  return NtSaved(
    NtProject.fromJson(body.object('project')),
    _text(body['message']),
  );
}

/// Câu báo `message` của máy chủ; rỗng khi không có.
String ntApiMessage(ApiResult result) {
  final data = result.data;
  return data is Json ? _text(data['message']) : '';
}
