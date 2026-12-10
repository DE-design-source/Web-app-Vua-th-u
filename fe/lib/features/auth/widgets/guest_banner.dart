import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ đầu Cài đặt của khách: "Bạn chưa đăng nhập", nút Đăng nhập / Đăng ký.
class GuestBanner extends StatelessWidget {
  const GuestBanner({
    super.key,
    required this.onLogin,
    required this.onRegister,
  });

  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) => AppCard(
    accent: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s3,
          children: [
            AppIconBox(AppIcons.camera, outlined: true),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s1,
                children: [
                  AppText(
                    'Bạn chưa đăng nhập',
                    bold: true,
                    tone: AppTone.onAccent,
                  ),
                  AppText(
                    'Đăng nhập để nhận được các tính năng vượt trội '
                    'từ Vua Thầu Map',
                    size: AppTextSize.small,
                    tone: AppTone.onAccent,
                  ),
                ],
              ),
            ),
          ],
        ),
        Row(
          spacing: AppSpace.s3,
          children: [
            Expanded(
              child: AppButton(
                label: 'Đăng nhập',
                variant: AppButtonVariant.brand,
                onPressed: onLogin,
              ),
            ),
            Expanded(
              child: AppButton(
                label: 'Đăng ký',
                variant: AppButtonVariant.onAccent,
                onPressed: onRegister,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
