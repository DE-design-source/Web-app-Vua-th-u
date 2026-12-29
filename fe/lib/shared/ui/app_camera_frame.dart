import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_camera_grid.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Tỉ lệ rộng / cao của khung ngắm theo chiều màn hình; null là phủ kín vùng ngắm.
/// [streamRatio] có thể nằm ngang (Android, iOS) hoặc đã xoay dọc sẵn (Safari iPhone), nên không đảo mù.
/// Cầm dọc ([fill]) thì khung ngắm 3:4, đúng phần ảnh chụp ra (ảnh cắt giữa về 3:4 khi in chữ);
/// hình được phóng cho kín khung, cắt phần thừa (xem [appCameraCover]).
double? appCameraPreviewRatio(
  double streamRatio, {
  required bool landscape,
  bool fill = true,
}) {
  if (fill && !landscape) return appPhotoRatio;
  if (!streamRatio.isFinite || streamRatio <= 0) return null;
  final wide = streamRatio >= 1 ? streamRatio : 1 / streamRatio;
  return landscape ? wide : 1 / wide;
}

/// Rộng / cao của ảnh chụp khi cầm dọc.
const double appPhotoRatio = 3 / 4;

/// Phóng hình [preview] cho kín vùng ngắm, cắt phần thừa, không méo. Web: thẻ video tự phủ kín sẵn.
Widget appCameraCover(
  Widget preview,
  double streamRatio, {
  required bool landscape,
  bool isWeb = kIsWeb,
}) {
  final ratio = appCameraPreviewRatio(
    streamRatio,
    landscape: landscape,
    fill: false,
  );
  if (isWeb || landscape || ratio == null) return preview;
  const width = 400.0;
  return FittedBox(
    fit: BoxFit.cover,
    clipBehavior: Clip.hardEdge,
    child: SizedBox(width: width, height: width / ratio, child: preview),
  );
}

/// Chiều cao dải xanh chứa hàng nút trên cùng của màn chụp.
const double appCameraBandHeight = AppSize.header + AppSpace.s2;

/// Khung màn máy ảnh toàn màn hình nền tối, dải đầu xanh chuyển màu (phủ cả thanh trạng thái);
/// không AppBar, nội dung nằm trong SafeArea.
class AppCameraFrame extends StatelessWidget {
  const AppCameraFrame({super.key, required this.child, this.bottomBar});

  final Widget child;

  /// Thanh dưới nền sáng (thanh tab của khung chính), nằm ngoài vùng xanh.
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      // Màn chụp luôn nền tối, kể cả khi app dùng giao diện sáng.
      backgroundColor: AppColors.dark.bg,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top + appCameraBandHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [c.brandStrong, c.brand, c.brandSoft],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: SafeArea(bottom: bottomBar == null, child: child),
          ),
        ],
      ),
      bottomNavigationBar: bottomBar,
    );
  }
}

/// Ảnh xem trước đủ khung như máy ảnh của điện thoại (không phóng cho kín, không cắt), sát đáy vùng ngắm.
/// [aspectRatio] là rộng / cao lúc hiển thị, null thì phủ kín vùng ngắm; [grid] vẽ lưới chia ba đúng trên phần ảnh.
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

  final double? aspectRatio;
  final Widget preview;
  final bool grid;
  final VoidCallback? onPinchStart;
  final ValueChanged<double>? onPinch;

  @override
  Widget build(BuildContext context) {
    final start = onPinchStart;
    final pinch = onPinch;
    final ratio = aspectRatio;
    final frame = ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppRadius.xl),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [preview, if (grid) const AppCameraGrid()],
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleStart: start == null ? null : (_) => start(),
      onScaleUpdate: pinch == null
          ? null
          : (d) {
              if (d.pointerCount > 1) pinch(d.scale);
            },
      child: ratio == null
          ? SizedBox.expand(child: frame)
          : Align(
              alignment: Alignment.bottomCenter,
              child: AspectRatio(aspectRatio: ratio, child: frame),
            ),
    );
  }
}

/// Vùng ảnh bo góc dưới: chừa dải đầu cho hàng nút, khung ngắm bên dưới (tối dần về đáy để đọc được chữ),
/// rồi các lớp phủ.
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
    final shade = AppColors.dark.bg;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppRadius.xl),
      ),
      child: Stack(
        children: [
          Positioned(
            top: appCameraBandHeight,
            left: 0,
            right: 0,
            bottom: 0,
            child: viewfinder,
          ),
          Positioned(
            top: appCameraBandHeight,
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.14, 0.68, 1],
                    colors: [
                      shade.withValues(alpha: 0.25),
                      shade.withValues(alpha: 0),
                      shade.withValues(alpha: 0),
                      shade.withValues(alpha: 0.7),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ...overlays,
        ],
      ),
    );
  }
}
