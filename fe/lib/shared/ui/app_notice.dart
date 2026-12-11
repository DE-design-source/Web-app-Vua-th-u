import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

OverlayEntry? _notice;

/// Thông báo ngắn: thẻ trắng giữa màn hình (chuông vàng + câu báo), tự ẩn sau vài giây; không chặn chạm vào màn bên dưới.
void showAppSnackBar(BuildContext context, String message) {
  final overlay =
      Navigator.maybeOf(context, rootNavigator: true)?.overlay ??
      Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null || message.trim().isEmpty) return;
  _notice?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _AppNotice(
      message: message,
      onDone: () {
        if (_notice != entry) return;
        _notice = null;
        entry.remove();
      },
    ),
  );
  _notice = entry;
  overlay.insert(entry);
}

class _AppNotice extends StatefulWidget {
  const _AppNotice({required this.message, required this.onDone});

  final String message;
  final VoidCallback onDone;

  @override
  State<_AppNotice> createState() => _AppNoticeState();
}

class _AppNoticeState extends State<_AppNotice>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade;
  Timer? _life;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: AppMotion.fast * 2)
      ..forward();
    _life = Timer(
      Duration(milliseconds: 3500 + 40 * widget.message.length.clamp(0, 75)),
      _close,
    );
  }

  Future<void> _close() async {
    if (_closing || !mounted) return;
    _closing = true;
    _life?.cancel();
    await _fade.reverse().orCancel.catchError((_) {});
    widget.onDone();
  }

  @override
  void dispose() {
    _life?.cancel();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final curve = CurvedAnimation(parent: _fade, curve: Curves.easeOutCubic);
    final card = Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s5,
        AppSpace.s5,
        AppSpace.s5,
        AppSpace.s4,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderStrong),
        boxShadow: const [AppShadow.lg],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSize.iconLg,
            height: AppSize.iconLg,
            decoration: BoxDecoration(
              color: c.accentTint,
              shape: BoxShape.circle,
            ),
            child: Icon(AppIcons.notice, size: AppSize.icon, color: c.onAccent),
          ),
          const SizedBox(height: AppSpace.s3),
          AppText(widget.message, strong: true, align: TextAlign.center),
        ],
      ),
    );
    return Positioned.fill(
      child: IgnorePointer(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
            child: FadeTransition(
              opacity: curve,
              child: ScaleTransition(
                scale: Tween(begin: 0.94, end: 1.0).animate(curve),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Material(type: MaterialType.transparency, child: card),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
