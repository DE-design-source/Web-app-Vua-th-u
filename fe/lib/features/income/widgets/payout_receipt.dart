import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/layout/app_viewer_frame.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "Ảnh biên lai": ảnh kế toán gửi, bấm để phóng to; chưa có thì báo dùng mã giao dịch.
class PayoutReceipt extends StatelessWidget {
  const PayoutReceipt({super.key, required this.code, required this.source});

  /// Mã phiếu chi, như "PC-00003".
  final String code;

  /// Null khi kế toán chưa gửi ảnh biên lai.
  final AppPhotoSource? source;

  @override
  Widget build(BuildContext context) {
    final photo = source;
    if (photo == null) {
      return const AppCard(
        child: AppText(
          'Kế toán chưa gửi ảnh biên lai. Mã giao dịch ở trên dùng để đối '
          'chiếu với ngân hàng.',
          tone: AppTone.muted,
        ),
      );
    }
    return Semantics(
      button: true,
      label: 'Ảnh biên lai chuyển khoản, bấm để phóng to',
      child: GestureDetector(
        onTap: () => showAppViewer(
          context,
          (_) => Theme(
            data: AppTheme.dark,
            child: AppViewerFrame(
              title: 'Biên lai $code',
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: AppPhoto(
                    source: photo,
                    fit: BoxFit.contain,
                    label: 'Ảnh biên lai',
                  ),
                ),
              ),
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppPhoto(source: photo, label: 'Ảnh biên lai'),
                const PositionedDirectional(
                  end: AppSpace.s3,
                  bottom: AppSpace.s3,
                  child: AppPill(
                    'Bấm để xem rõ',
                    icon: Icons.visibility_outlined,
                    onPhoto: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
