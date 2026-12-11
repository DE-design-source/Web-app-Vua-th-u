import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tài khoản chưa có tên (cá nhân bấm "Để sau" lúc đăng ký): nhắc thêm tên để in lên ảnh nhật ký.
class HomeNamePrompt extends StatelessWidget {
  const HomeNamePrompt({super.key, required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s3,
          children: [
            AppIconBox(AppIcons.company),
            Expanded(
              child: AppText(
                'Thêm họ tên hoặc tên công ty để in lên ảnh nhật ký và hồ sơ năng lực. '
                'Chưa có tên thì ảnh không in tên.',
              ),
            ),
          ],
        ),
        AppButton(
          label: 'Thêm tên',
          icon: AppIcons.add,
          variant: AppButtonVariant.outline,
          onPressed: onAdd,
        ),
      ],
    ),
  );
}
