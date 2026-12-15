import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_form_controller.dart';
import 'package:buildmap/features/contractor/widgets/form_pick_field.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Địa chỉ*: Tỉnh / Thành phố + Phường / Xã, số nhà tên đường, dòng xem trước + Ghim trên bản đồ.
class FormAddress extends StatelessWidget {
  const FormAddress({
    super.key,
    required this.controller,
    required this.street,
    required this.onPickProvince,
    required this.onPickWard,
    required this.onPin,
  });

  final ContractorFormController controller;
  final TextEditingController street;
  final VoidCallback onPickProvince;
  final VoidCallback onPickWard;
  final VoidCallback onPin;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final busy = controller.isBusy;
    final pinned = controller.pinStart != null;
    final preview = controller.preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        const AppText('Địa chỉ *', size: AppTextSize.small, strong: true),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s2,
          children: [
            Expanded(
              child: FormPickField(
                label: 'Tỉnh / Thành phố *',
                value: controller.province,
                placeholder: 'Chọn tỉnh',
                error: controller.provinceError,
                onTap: busy ? null : onPickProvince,
              ),
            ),
            Expanded(
              child: FormPickField(
                label: 'Phường / Xã *',
                value: controller.ward,
                placeholder: 'Chọn phường',
                error: controller.wardError,
                onTap: busy ? null : onPickWard,
              ),
            ),
          ],
        ),
        AppTextField(
          label: 'Số nhà, tên đường',
          controller: street,
          placeholder: 'Số nhà, tên đường',
          keyboardType: TextInputType.streetAddress,
          enabled: !busy,
          onChanged: controller.setStreet,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s2,
          children: [
            Icon(
              pinned ? AppIcons.check : AppIcons.place,
              size: AppSize.icon,
              color: pinned ? c.success : c.primary,
            ),
            Expanded(
              child: AppText(
                preview.isEmpty ? 'Chọn tỉnh, phường và nhập số nhà' : preview,
                size: AppTextSize.small,
                tone: AppTone.muted,
              ),
            ),
          ],
        ),
        AppLinkButton(
          label: pinned ? 'Đã ghim · sửa' : 'Ghim trên bản đồ',
          onPressed: busy ? null : onPin,
        ),
      ],
    );
  }
}
