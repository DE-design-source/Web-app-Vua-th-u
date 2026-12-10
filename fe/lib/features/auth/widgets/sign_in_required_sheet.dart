import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khách bấm việc cần tài khoản (gửi hồ sơ, logo, thông báo...): mời đăng nhập; trả true khi chọn Đăng nhập / Tạo tài khoản.
class SignInRequiredSheet extends StatelessWidget {
  const SignInRequiredSheet({super.key});

  static const List<String> _perks = [
    'Ảnh tự đóng dấu ngày giờ & GPS',
    'Gửi báo cáo tiến độ',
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
        const Padding(
          padding: EdgeInsets.only(top: AppSpace.s4, bottom: AppSpace.s1),
          child: Center(
            child: AppIconBox(
              AppIcons.camera,
              highlighted: true,
              badge: AppIcons.lock,
            ),
          ),
        ),
        const AppText(
          'Bạn phải đăng nhập để thực hiện tính năng này',
          size: AppTextSize.title,
          bold: true,
          align: TextAlign.center,
        ),
        const AppText(
          'Chỉ mất 30 giây với số điện thoại. Ảnh và dự án của bạn sẽ được '
          'lưu lại an toàn.',
          tone: AppTone.muted,
          align: TextAlign.center,
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: ColoredBox(
            color: c.surfaceAlt,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s2,
                children: [
                  for (final perk in _perks)
                    Row(
                      spacing: AppSpace.s2,
                      children: [
                        Icon(
                          AppIcons.done,
                          size: AppSize.icon,
                          color: c.success,
                        ),
                        Expanded(
                          child: AppText(
                            perk,
                            size: AppTextSize.small,
                            strong: true,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        AppButton(
          label: 'Đăng nhập',
          onPressed: () => Navigator.pop(context, true),
        ),
        // Màn đăng nhập cũng là màn tạo tài khoản (SĐT chưa có thì chọn vai trò, đăng ký).
        AppButton(
          label: 'Tạo tài khoản',
          variant: AppButtonVariant.secondary,
          onPressed: () => Navigator.pop(context, true),
        ),
        AppButton(
          label: 'Để sau',
          variant: AppButtonVariant.ghost,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    );
  }
}
