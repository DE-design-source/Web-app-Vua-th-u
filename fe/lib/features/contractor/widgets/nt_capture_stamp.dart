import 'dart:async';

import 'package:buildmap/core/device/capture_location.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/shared/ui/app_camera_stamp.dart';
import 'package:buildmap/shared/ui/app_progress.dart';
import 'package:material_ui/material_ui.dart';

const List<String> _week = [
  'Thứ hai',
  'Thứ ba',
  'Thứ tư',
  'Thứ năm',
  'Thứ sáu',
  'Thứ bảy',
  'Chủ nhật',
];

String _two(int n) => n.toString().padLeft(2, '0');

/// "Thứ Tư, 02 Tháng 12, 2026 11:53" giờ Việt Nam.
String ntStampClock(DateTime value) {
  final t = toVietnam(value);
  return '${_week[t.weekday - 1]}, ${_two(t.day)} tháng ${t.month}, '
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
) => ntStampLinesAt(controller.place, takenAt);

/// Như [ntStampLines] theo vị trí đã chốt lúc bấm chụp.
List<String> ntStampLinesAt(CapturePlace place, DateTime takenAt) {
  final (:position, :address) = place;
  return [
    ntStampClock(takenAt),
    if (address.isNotEmpty) address,
    if (position != null) ntCoordText(position) else 'Đang lấy vị trí GPS…',
  ];
}

/// Xem trước dải chữ trên khung ngắm (không ghi vào ảnh): giờ, địa chỉ, toạ độ; logo / tên in trên ảnh ở góc dưới phải;
/// dưới là thanh vạch, mỗi ảnh đã chụp một vạch, ảnh mới nhất màu vàng.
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
    final taken = controller.shots.length;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          AppCameraStamp(
            lines: ntStampLines(controller, _now),
            corner: switch (controller.logo) {
              final logo? => Image.memory(
                logo,
                height: AppSize.iconLg * controller.brandScale,
                semanticLabel: 'Logo công ty',
              ),
              null when brand.isNotEmpty => AppCameraBrandName(brand),
              null => null,
            },
          ),
          if (taken > 0)
            AppSegmentBar(
              total: taken,
              filled: taken,
              colors: [
                for (var i = 0; i < taken; i++)
                  i == taken - 1
                      ? AppColors.of(context).accent
                      : AppColors.dark.primary,
              ],
            ),
        ],
      ),
    );
  }
}
