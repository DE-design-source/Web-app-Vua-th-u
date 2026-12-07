import 'dart:async';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:material_ui/material_ui.dart';

const List<String> _week = [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ Nhật',
];

String _two(int n) => n.toString().padLeft(2, '0');

/// "Thứ Tư, 02 Tháng 12, 2026 11:53" giờ Việt Nam.
String ntStampClock(DateTime value) {
  final t = toVietnam(value);
  return '${_week[t.weekday - 1]}, ${_two(t.day)} Tháng ${t.month}, '
      '${t.year} ${_two(t.hour)}:${_two(t.minute)}';
}

/// "Thứ Tư, 02/12/2026 · 11:53" giờ Việt Nam (đầu màn Xác nhận nhật ký).
String ntReviewClock(DateTime value) {
  final t = toVietnam(value);
  return '${_week[t.weekday - 1]}, ${_two(t.day)}/${_two(t.month)}/${t.year}'
      ' · ${_two(t.hour)}:${_two(t.minute)}';
}

/// "16.060000°N, 108.220000°E"
String ntCoordText(DevicePosition p) =>
    '${p.lat.abs().toStringAsFixed(6)}°${p.lat < 0 ? 'S' : 'N'}, '
    '${p.lng.abs().toStringAsFixed(6)}°${p.lng < 0 ? 'W' : 'E'}';

/// Các dòng in bên phải vạch dọc: giờ, địa chỉ (nếu có), toạ độ.
List<String> ntStampLines(
  ContractorCaptureController controller,
  DateTime takenAt,
) {
  final position = controller.location?.position;
  return [
    ntStampClock(takenAt),
    if (controller.address.isNotEmpty) controller.address,
    if (position != null) ntCoordText(position) else 'Đang lấy vị trí GPS…',
  ];
}

/// Xem trước dải chữ trên khung ngắm (không ghi vào ảnh): tên in trên ảnh, giờ, địa chỉ, toạ độ.
class NtCaptureStamp extends StatefulWidget {
  const NtCaptureStamp({super.key, required this.controller});

  final ContractorCaptureController controller;

  @override
  State<NtCaptureStamp> createState() => _NtCaptureStampState();
}

class _NtCaptureStampState extends State<NtCaptureStamp> {
  late final Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() => _now = DateTime.now()),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final brand = controller.brand;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s3,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s2,
        children: [
          if (controller.logo != null || brand.isNotEmpty)
            AppCameraPill(
              controller.logo != null ? 'Logo công ty' : brand,
              dot: AppColors.of(context).accent,
            ),
          AppCameraStamp(lines: ntStampLines(controller, _now)),
        ],
      ),
    );
  }
}
