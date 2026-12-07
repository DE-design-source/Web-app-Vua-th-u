import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Ô chọn mở bảng tìm (tỉnh / phường): giá trị hoặc chữ gợi ý, mũi tên xuống.
class FormPickField extends StatelessWidget {
  const FormPickField({
    super.key,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
    this.error,
  });

  final String label;
  final String value;
  final String placeholder;
  final VoidCallback? onTap;
  final String? error;

  @override
  Widget build(BuildContext context) => AppFieldFrame(
    label: label,
    error: error,
    child: Semantics(
      button: true,
      label: '$label: ${value.isEmpty ? placeholder : value}',
      excludeSemantics: true,
      child: AppCard(
        onTap: onTap,
        padded: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.control),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
            child: Row(
              spacing: AppSpace.s1,
              children: [
                Expanded(
                  child: AppText(
                    value.isEmpty ? placeholder : value,
                    tone: value.isEmpty ? AppTone.subtle : AppTone.normal,
                    strong: value.isNotEmpty,
                    maxLines: 1,
                  ),
                ),
                Icon(
                  AppIcons.expandMore,
                  size: AppSize.icon,
                  color: AppColors.of(context).textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
