import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Nháy đen một phát trên khung ngắm mỗi lần bấm chụp, như iPhone, để biết đã chụp (góp ý 30/12/2026).
/// [count] tăng một mỗi lần bấm chụp.
class AppCameraFlash extends StatefulWidget {
  const AppCameraFlash({super.key, required this.count});

  final int count;

  @override
  State<AppCameraFlash> createState() => _AppCameraFlashState();
}

class _AppCameraFlashState extends State<AppCameraFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: AppMotion.fast * 2,
  );

  @override
  void didUpdateWidget(AppCameraFlash old) {
    super.didUpdateWidget(old);
    if (widget.count != old.count) _fade.reverse(from: 1);
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: FadeTransition(
      opacity: _fade,
      child: ColoredBox(color: AppColors.of(context).media),
    ),
  );
}
