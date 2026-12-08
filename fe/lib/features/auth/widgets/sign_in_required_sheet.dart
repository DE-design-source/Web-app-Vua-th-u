import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khách bấm việc cần tài khoản (gửi hồ sơ): mời đăng nhập; trả true khi chọn Đăng nhập / Tạo tài khoản.
class SignInRequiredSheet extends StatelessWidget {
  const SignInRequiredSheet({super.key});

  static const List<String> _perks = [
    'Ảnh tự đóng dấu ngày giờ & GPS',
    'Gửi hồ sơ công trình, nhận tiền',
    'Lưu trữ hồ sơ công trình không giới hạn',
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const Center(child: AppIconBox(AppIcons.camera, highlighted: true)),
        const AppText(
          'Bạn phải đăng nhập để thực hiện tính năng này',
          size: AppTextSize.title,
          bold: true,
          align: TextAlign.center,
        ),
        const AppText(
          'Chỉ mất 30 giây với số điện thoại. Ảnh và hồ sơ của bạn sẽ được '
          'lưu lại an toàn.',
          tone: AppTone.muted,
          align: TextAlign.center,
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s2,
            children: [
              for (final perk in _perks)
                Row(
                  spacing: AppSpace.s2,
                  children: [
                    Icon(AppIcons.done, size: AppSize.icon, color: c.success),
                    Expanded(child: AppText(perk, size: AppTextSize.small)),
                  ],
                ),
            ],
          ),
        ),
        AppButton(
          label: 'Đăng nhập',
          onPressed: () => Navigator.pop(context, true),
        ),
        AppButton(
          label: 'Tạo tài khoản',
          variant: AppButtonVariant.secondary,
          onPressed: () => Navigator.pop(context, true),
        ),
        Center(
          child: AppLinkButton(
            label: 'Để sau',
            onPressed: () => Navigator.pop(context, false),
          ),
        ),
      ],
    );
  }
}
