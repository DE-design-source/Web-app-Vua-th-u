import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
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

/// Hộp thoại giữa màn hình với nội dung tự chọn, nền phủ tối, nút đóng góc trên phải.
/// [dismissible] false: bấm ra ngoài không tắt, chỉ tắt bằng nút đóng.
Future<T?> showAppDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  final c = AppColors.of(context);
  return showDialog<T>(
    context: context,
    barrierColor: c.overlay,
    barrierDismissible: dismissible,
    builder: (context) => Stack(
      children: [
        Dialog(
          backgroundColor: c.surface,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s6,
            vertical: AppSpace.s12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s5),
            child: builder(context),
          ),
        ),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s2),
              child: AppIconButton(
                icon: AppIcons.close,
                label: 'Đóng',
                color: c.onBrand,
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
