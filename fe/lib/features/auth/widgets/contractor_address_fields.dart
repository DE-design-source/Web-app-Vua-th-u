import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Địa chỉ nhà thầu: tỉnh / thành rồi phường / xã (không bắt buộc).
class ContractorAddressFields extends StatelessWidget {
  const ContractorAddressFields({super.key, required this.controller});

  final RegisterContractorController controller;

  @override
  Widget build(BuildContext context) {
    final province = controller.province;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        const AppText('Địa chỉ', strong: true),
        if (controller.divisionError.isNotEmpty) ...[
          AppAlert(controller.divisionError, tone: AppStatusTone.bad),
          AppLinkButton(
            label: 'Tải lại danh sách tỉnh',
            onPressed: () => unawaited(controller.loadDivisions()),
          ),
        ],
        AppSelectField(
          label: 'Tỉnh / Thành phố',
          options: controller.provinceNames,
          value: province,
          placeholder: controller.loadingDivisions
              ? 'Đang tải danh sách tỉnh'
              : 'Chọn tỉnh',
          enabled: !controller.busy && controller.divisions.isNotEmpty,
          onChanged: controller.setProvince,
        ),
        AppSelectField(
          label: 'Phường / Xã',
          options: controller.wardNames,
          value: controller.ward,
          placeholder: province.isEmpty ? 'Chọn tỉnh trước' : 'Chọn phường',
          enabled: !controller.busy && province.isNotEmpty,
          onChanged: controller.setWard,
        ),
      ],
    );
  }
}
