import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Hỏi lại trước thao tác quan trọng; true khi người dùng đồng ý.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.of(context).surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      title: AppText(title, size: AppTextSize.large, strong: true),
      content: AppText(message, tone: AppTone.muted),
      actions: [
        AppButton(
          label: 'Hủy',
          variant: AppButtonVariant.ghost,
          expand: false,
          onPressed: () => Navigator.pop(context, false),
        ),
        AppButton(
          label: confirmLabel,
          variant: danger ? AppButtonVariant.danger : AppButtonVariant.primary,
          expand: false,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.of(context).surface,
  builder: (context) => Padding(
    padding: EdgeInsets.only(
      left: AppSpace.s4,
      right: AppSpace.s4,
      top: AppSpace.s5,
      bottom: AppSpace.s5 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: SingleChildScrollView(child: builder(context)),
  ),
);
