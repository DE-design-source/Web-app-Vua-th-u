import 'package:buildmap/features/contractor/contractor_model.dart';

/// Dữ liệu gửi khi tạo / sửa dự án (`POST`, `PUT /nt/projects`).
class NtProjectInput {
  const NtProjectInput({
    required this.name,
    this.address = '',
    this.province = '',
    this.ward = '',
    this.street = '',
    this.kind = '',
    this.status = NtStatus.dangThiCong,
    this.finishedYear,
    this.progress,
    this.lat,
    this.lng,
    this.requestId = '',
  });

  /// Đổi tình trạng như nút "Đánh dấu hoàn thành" của app cũ: giữ tên, địa chỉ, loại.
  factory NtProjectInput.withStatus(NtProject project, NtStatus status) =>
      NtProjectInput(
        name: project.name,
        address: project.address,
        kind: project.kind,
        status: status,
      );

  final String name;

  /// Địa chỉ 1 dòng: chỉ dùng khi không có tỉnh / phường.
  final String address;
  final String province;
  final String ward;
  final String street;
  final String kind;
  final NtStatus status;

  /// Chỉ gửi khi [status] là hoàn thành.
  final int? finishedYear;

  /// Tiến độ 0-100, chỉ gửi khi sửa dự án đang thi công.
  final int? progress;
  final double? lat;
  final double? lng;

  /// Mã chống tạo trùng (chỉ khi tạo): bấm Lưu lại sau lỗi mạng gửi cùng mã, máy chủ trả lại dự án đã tạo.
  final String requestId;

  Map<String, Object?> toJson() => {
    'name': name,
    if (address.isNotEmpty) 'address': address,
    'province': province,
    'ward': ward,
    'street': street,
    'kind': kind,
    'status': status.apiValue,
    if (status == NtStatus.hoanThanh && finishedYear != null)
      'finished_year': finishedYear,
    if (status == NtStatus.dangThiCong && progress != null)
      'progress': progress,
    if (lat != null && lng != null) ...{'lat': lat, 'lng': lng},
    if (requestId.isNotEmpty) 'request_id': requestId,
  };
}
