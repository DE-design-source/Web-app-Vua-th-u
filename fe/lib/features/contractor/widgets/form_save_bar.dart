import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_form_controller.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nút cố định cuối trang: lỗi của máy chủ, Tạo dự án / Lưu dự án.
class FormSaveBar extends StatelessWidget {
  const FormSaveBar({
    super.key,
    required this.controller,
    required this.onSave,
  });

  final ContractorFormController controller;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final error = controller.error;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        if (error.isNotEmpty)
          AppText(error, size: AppTextSize.small, tone: AppTone.danger),
        AppButton(
          label: switch (controller.busy) {
            NtFormBusy.none => controller.isEditing ? 'Lưu dự án' : 'Tạo dự án',
            NtFormBusy.saving => 'Đang lưu…',
            NtFormBusy.uploading => 'Đang tải ảnh…',
          },
          loading: controller.isBusy,
          onPressed: onSave,
        ),
      ],
    );
  }
}
