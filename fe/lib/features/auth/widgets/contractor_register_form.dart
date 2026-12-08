import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:buildmap/features/auth/widgets/contractor_address_fields.dart';
import 'package:buildmap/features/auth/widgets/contractor_logo_pick.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Ô nhập của màn "Hồ sơ nhà thầu" (đăng ký 2/2): công ty, lĩnh vực, khu vực, logo, người liên hệ.
class ContractorRegisterForm extends StatelessWidget {
  const ContractorRegisterForm({
    super.key,
    required this.controller,
    required this.name,
    required this.phone,
    required this.company,
    required this.street,
    required this.showPhone,
    this.onPickLogo,
  });

  final RegisterContractorController controller;
  final TextEditingController name;
  final TextEditingController phone;
  final TextEditingController company;
  final TextEditingController street;
  final bool showPhone;

  /// Chọn logo từ máy; null thì không có ô logo.
  final VoidCallback? onPickLogo;

  @override
  Widget build(BuildContext context) {
    final fields = controller.fields;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        AppTextField(
          label: 'Tên công ty',
          controller: company,
          placeholder: 'Công ty TNHH Xây dựng ...',
          error: fields['company'],
          maxLength: 200,
        ),
        const Row(
          children: [
            Expanded(child: AppText('Lĩnh vực nhận thầu', strong: true)),
            AppText('Chọn nhiều', size: AppTextSize.small, tone: AppTone.muted),
          ],
        ),
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s2,
          children: [
            for (final c in contractorCategories)
              AppFilterChip(
                label: c,
                selected: controller.isPicked(c),
                onTap: () => controller.toggleCategory(c),
              ),
          ],
        ),
        const AppText('Khu vực hoạt động', strong: true),
        ContractorAddressFields(controller: controller),
        AppTextField(
          label: 'Số nhà, tên đường',
          controller: street,
          placeholder: 'VD: 12 Nguyễn Huệ',
          maxLength: 200,
        ),
        if (onPickLogo case final onPick?)
          ContractorLogoPick(
            fileName: controller.logo?.name,
            onPick: onPick,
            onClear: controller.clearLogo,
          ),
        AppTextField(
          label: 'Họ tên người liên hệ',
          controller: name,
          placeholder: 'Nguyễn Văn A',
          error: fields['name'],
          maxLength: 100,
          autofillHints: const [AutofillHints.name],
        ),
        if (showPhone || fields['phone'] != null)
          AppTextField(
            label: 'Số điện thoại',
            controller: phone,
            placeholder: '0901234567',
            error: fields['phone'],
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
          ),
        if (controller.error.isNotEmpty)
          AppAlert(controller.error, tone: AppStatusTone.bad),
      ],
    );
  }
}
