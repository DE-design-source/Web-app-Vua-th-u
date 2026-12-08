import 'dart:async';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:buildmap/shared/ui/app_camera_stamp.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// "Thứ Tư, 02 Tháng 12, 2026 11:53" theo giờ của máy.
String captureClockText(DateTime local) {
  unawaited(initializeDateFormatting('vi'));
  final day = DateFormat('EEEE', 'vi').format(local);
  final rest = DateFormat("dd 'Tháng' M, yyyy HH:mm", 'vi').format(local);
  return '${day[0].toUpperCase()}${day.substring(1)}, $rest';
}

/// "10.778767°N, 106.713148°E"
String captureCoordText(DevicePosition p) =>
    '${p.lat.abs().toStringAsFixed(6)}°${p.lat < 0 ? 'S' : 'N'}, '
    '${p.lng.abs().toStringAsFixed(6)}°${p.lng < 0 ? 'W' : 'E'}';

/// Các dòng in lên ảnh chụp lúc [takenAt]: giờ, địa chỉ nếu có, toạ độ (hoặc "Chưa có vị trí").
List<String> captureStampLines(CaptureController controller, DateTime takenAt) {
  final position = controller.location?.position;
  return [
    captureClockText(takenAt.toLocal()),
    if (controller.address.isNotEmpty) controller.address,
    if (position != null) captureCoordText(position) else 'Chưa có vị trí',
  ];
}

/// Lớp chữ trên khung ngắm (không ghi vào ảnh): giờ, vị trí và logo.
class CaptureStamp extends StatefulWidget {
  const CaptureStamp({super.key, required this.controller});

  final CaptureController controller;

  @override
  State<CaptureStamp> createState() => _CaptureStampState();
}

class _CaptureStampState extends State<CaptureStamp> {
  late Timer _timer;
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

  String get _place {
    final controller = widget.controller;
    final result = controller.location;
    final position = result?.position;
    if (position != null) return captureCoordText(position);
    if (controller.locating || result == null) return 'Đang lấy vị trí GPS...';
    return result.message;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.s4,
      vertical: AppSpace.s3,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppSpace.s3,
      children: [
        Expanded(
          child: AppCameraStamp(
            lines: [
              captureClockText(_now),
              if (widget.controller.address.isNotEmpty)
                widget.controller.address,
              _place,
            ],
          ),
        ),
        const AppCameraBrandMark(),
      ],
    ),
  );
}
