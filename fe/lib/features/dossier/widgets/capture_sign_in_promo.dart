import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khách chụp tới ảnh thứ 15, 30, 45...: hiện hộp mời đăng nhập giữa màn (chỉ tắt bằng nút X).
class CaptureSignInPromo extends StatefulWidget {
  const CaptureSignInPromo({
    super.key,
    required this.controller,
    required this.isGuest,
    required this.onSignIn,
    required this.child,
  });

  static const int every = 15;

  final CaptureController controller;
  final bool Function() isGuest;
  final Future<void> Function(BuildContext context) onSignIn;
  final Widget child;

  @override
  State<CaptureSignInPromo> createState() => _CaptureSignInPromoState();
}

class _CaptureSignInPromoState extends State<CaptureSignInPromo> {
  late int _seen = widget.controller.shotsTaken;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    // Màn chụp (con) huỷ controller trước khung này.
    if (!widget.controller.closed) widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final taken = widget.controller.shotsTaken;
    if (taken == _seen) return;
    final every = CaptureSignInPromo.every;
    final crossed = taken ~/ every > _seen ~/ every;
    _seen = taken;
    if (!crossed || !mounted || !widget.isGuest()) return;
    unawaited(_show(taken ~/ every));
  }

  Future<void> _show(int round) async {
    final go = await showAppDialog<bool>(
      context,
      dismissible: false,
      builder: (_) => CaptureSignInPromoCard(round: round),
    );
    if (go == true && mounted) await widget.onSignIn(context);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Nội dung hộp mời: lần lẻ (ảnh 15, 45...) nói về logo, lần chẵn (ảnh 30, 60...) nói về khách hàng.
class CaptureSignInPromoCard extends StatelessWidget {
  const CaptureSignInPromoCard({super.key, required this.round});

  final int round;

  @override
  Widget build(BuildContext context) {
    final logo = round.isOdd;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s6,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s3,
          children: [
            AppIconBox(logo ? AppIcons.image : AppIcons.people, warm: !logo),
            Expanded(
              child: AppText(
                logo
                    ? 'Đăng nhập và đưa logo của bạn vào hình ảnh đầy chuyên nghiệp.'
                    : 'Đăng nhập và kết nối khách hàng tiềm năng mới cùng Vua Thầu.',
                strong: true,
              ),
            ),
          ],
        ),
        AppButton(
          label: 'Đăng nhập',
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
  }
}
