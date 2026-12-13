import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_camera_grid.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

const double _portraitRatio = 3 / 4;

/// Tỉ lệ rộng / cao của khung ngắm theo chiều màn hình. [streamRatio] có thể nằm ngang (Android, iOS)
/// hoặc đã xoay dọc sẵn (Safari iPhone), nên không được đảo mù.
/// Web xin được khung rất dài (4096x2160): [crop] thu về 3:4, thẻ video tự cắt chứ không méo hình.
double appCameraPreviewRatio(
  double streamRatio, {
  required bool landscape,
  bool crop = kIsWeb,
}) {
  if (!streamRatio.isFinite || streamRatio <= 0) {
    return landscape ? 1 / _portraitRatio : _portraitRatio;
  }
  final wide = streamRatio >= 1 ? streamRatio : 1 / streamRatio;
  if (landscape) return wide;
  final tall = 1 / wide;
  return crop && tall < _portraitRatio ? _portraitRatio : tall;
}

/// Khung màn máy ảnh toàn màn hình nền xanh đậm, không AppBar; nội dung nằm trong SafeArea.
class AppCameraFrame extends StatelessWidget {
  const AppCameraFrame({super.key, required this.child, this.bottomBar});

  final Widget child;

  /// Thanh dưới nền sáng (thanh tab của khung chính), nằm ngoài vùng xanh.
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.of(context).brandStrong,
    resizeToAvoidBottomInset: false,
    body: SafeArea(bottom: bottomBar == null, child: child),
    bottomNavigationBar: bottomBar,
  );
}

/// Ảnh xem trước đủ khung như máy ảnh của điện thoại (không phóng cho kín, không cắt), sát đáy vùng ngắm.
/// [aspectRatio] là rộng / cao lúc hiển thị; [grid] vẽ lưới chia ba đúng trên phần ảnh.
/// Chụm / mở hai ngón trên vùng ngắm: [onPinchStart] rồi [onPinch] với tỉ lệ so với lúc bắt đầu.
class AppCameraPreviewBox extends StatelessWidget {
  const AppCameraPreviewBox({
    super.key,
    required this.aspectRatio,
    required this.preview,
    this.grid = false,
    this.onPinchStart,
    this.onPinch,
  });

  final double aspectRatio;
  final Widget preview;
  final bool grid;
  final VoidCallback? onPinchStart;
  final ValueChanged<double>? onPinch;

  @override
  Widget build(BuildContext context) {
    final start = onPinchStart;
    final pinch = onPinch;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleStart: start == null ? null : (_) => start(),
      onScaleUpdate: pinch == null
          ? null
          : (d) {
              if (d.pointerCount > 1) pinch(d.scale);
            },
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(AppRadius.xl),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [preview, if (grid) const AppCameraGrid()],
            ),
          ),
        ),
      ),
    );
  }
}

/// Vùng ảnh bo góc dưới: dải xanh đậm bo góc dưới ở đầu (sau thanh nút), khung ngắm bên dưới dải, rồi các lớp phủ.
class AppCameraViewport extends StatelessWidget {
  const AppCameraViewport({
    super.key,
    required this.viewfinder,
    required this.overlays,
  });

  final Widget viewfinder;

  /// Thanh nút trên, dòng giờ / vị trí... vẽ đè lên khung ngắm.
  final List<Widget> overlays;

  @override
  Widget build(BuildContext context) {
    const bottom = BorderRadius.vertical(bottom: Radius.circular(AppRadius.xl));
    const band = AppSize.header + AppSpace.s2;
    return ClipRRect(
      borderRadius: bottom,
      child: Stack(
        children: [
          Positioned(
            top: band,
            left: 0,
            right: 0,
            bottom: 0,
            child: viewfinder,
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: band,
            child: ClipRRect(
              borderRadius: bottom,
              child: ColoredBox(color: AppColors.of(context).brandStrong),
            ),
          ),
          ...overlays,
        ],
      ),
    );
  }
}
