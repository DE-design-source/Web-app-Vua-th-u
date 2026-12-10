import 'package:buildmap/core/theme/app_tokens.dart';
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
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppFieldFrame(
      label: '',
      error: error,
      child: Semantics(
        button: true,
        label: '$label: ${value.isEmpty ? placeholder : value}',
        excludeSemantics: true,
        child: Material(
          color: c.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: error == null ? c.field : c.danger),
          ),
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.control),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s3,
                  vertical: AppSpace.s1,
                ),
                child: Row(
                  spacing: AppSpace.s1,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppText(
                            label,
                            size: AppTextSize.caption,
                            tone: AppTone.muted,
                            maxLines: 1,
                          ),
                          AppText(
                            value.isEmpty ? placeholder : value,
                            tone: value.isEmpty
                                ? AppTone.subtle
                                : AppTone.normal,
                            bold: value.isNotEmpty,
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      AppIcons.expandMore,
                      size: AppSize.icon,
                      color: c.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
