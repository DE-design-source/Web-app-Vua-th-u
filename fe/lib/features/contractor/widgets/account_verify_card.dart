import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tài khoản nhà thầu chưa được xác minh (NT3): báo và mời hỏi tiến độ qua chat hỗ trợ.
class AccountVerifyCard extends StatelessWidget {
  const AccountVerifyCard({super.key, required this.onAsk});

  final VoidCallback onAsk;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const Row(
          spacing: AppSpace.s3,
          children: [
            AppIconBox(AppIcons.shield, warm: true),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText('Đang xác minh tài khoản', strong: true),
                  AppText(
                    'Xác minh xong mới hiện ở Khám phá',
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                  ),
                ],
              ),
            ),
          ],
        ),
        AppButton(
          label: 'Hỏi tiến độ xác minh',
          icon: AppIcons.chat,
          variant: AppButtonVariant.secondary,
          onPressed: onAsk,
        ),
      ],
    ),
  );
}
