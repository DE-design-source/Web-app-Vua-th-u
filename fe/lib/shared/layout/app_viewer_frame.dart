import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khung xem ảnh toàn màn hình nền đen: nút Đóng tròn bên trái, tiêu đề (và [subtitle]) căn giữa, [action] bên phải.
class AppViewerFrame extends StatelessWidget {
  const AppViewerFrame({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;

  /// Nút tròn bên phải, ví dụ "Tải ảnh về"; null thì để trống cho tiêu đề cân giữa.
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final sub = subtitle;
    return Scaffold(
      backgroundColor: c.media,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpace.s3),
              child: Row(
                spacing: AppSpace.s2,
                children: [
                  AppCameraRoundButton(
                    icon: AppIcons.close,
                    label: 'Đóng',
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppText(
                          title,
                          tone: AppTone.onBrand,
                          bold: true,
                          maxLines: 1,
                          align: TextAlign.center,
                        ),
                        if (sub != null && sub.isNotEmpty)
                          AppText(
                            sub,
                            size: AppTextSize.small,
                            tone: AppTone.onBrand,
                            strong: true,
                            maxLines: 1,
                            align: TextAlign.center,
                          ),
                      ],
                    ),
                  ),
                  action ?? const SizedBox.square(dimension: AppSize.control),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Mở màn xem toàn màn hình (ảnh, video) đè lên trang hiện tại.
Future<void> showAppViewer(BuildContext context, WidgetBuilder builder) =>
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: builder));

/// Một ảnh trong màn xem: chụm 2 ngón hoặc chạm đúp để phóng (tối đa [maxScale] lần), đã phóng thì kéo xem chỗ khác,
/// chạm đúp lần nữa về vừa khung. [onZoomChanged] báo đang phóng hay không, để PageView khoá vuốt sang ảnh khác.
class AppZoomPage extends StatefulWidget {
  const AppZoomPage({super.key, required this.child, this.onZoomChanged});

  static const double maxScale = 5;
  static const double tapScale = 2.5;

  final Widget child;
  final ValueChanged<bool>? onZoomChanged;

  @override
  State<AppZoomPage> createState() => _AppZoomPageState();
}

class _AppZoomPageState extends State<AppZoomPage> {
  final TransformationController _zoom = TransformationController();
  Offset _tap = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_onTransform);
  }

  @override
  void dispose() {
    _zoom
      ..removeListener(_onTransform)
      ..dispose();
    super.dispose();
  }

  void _onTransform() {
    final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    _zoomed = zoomed;
    widget.onZoomChanged?.call(zoomed);
  }

  void _onDoubleTap() {
    if (_zoomed) {
      _zoom.value = Matrix4.identity();
      return;
    }
    // giữ nguyên điểm vừa chạm: dời ngược (s - 1) lần toạ độ điểm đó
    const s = AppZoomPage.tapScale;
    _zoom.value = Matrix4.identity()
      ..translateByDouble(-_tap.dx * (s - 1), -_tap.dy * (s - 1), 0, 1)
      ..scaleByDouble(s, s, 1, 1);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onDoubleTapDown: (d) => _tap = d.localPosition,
    onDoubleTap: _onDoubleTap,
    child: InteractiveViewer(
      transformationController: _zoom,
      maxScale: AppZoomPage.maxScale,
      child: widget.child,
    ),
  );
}
