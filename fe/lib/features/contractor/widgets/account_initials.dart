import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Ô tròn xanh đậm, chữ viết tắt màu vàng (công ty, chủ nhà).
class AccountInitials extends StatelessWidget {
  const AccountInitials(this.text, {super.key, this.large = false});

  final String text;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final side = large ? AppSize.header : AppSize.iconLg;
    return ClipOval(
      child: ColoredBox(
        color: AppColors.of(context).brand,
        child: SizedBox(
          width: side,
          height: side,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s1),
              child: FittedBox(
                child: AppText(
                  text,
                  size: large ? AppTextSize.large : AppTextSize.small,
                  tone: AppTone.accent,
                  bold: true,
                  maxLines: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
