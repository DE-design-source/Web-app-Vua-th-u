import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/register_ctv_controller.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Phần riêng của đăng ký Cộng tác viên (giống app cũ): tham gia Cá nhân / Tổ đội,
/// tên tổ đội và hạng mục khi là tổ đội, khu vực, số nhà.
class RegisterCtvForm extends StatelessWidget {
  const RegisterCtvForm({
    super.key,
    required this.picks,
    required this.company,
    required this.street,
    required this.enabled,
  });

  final RegisterCtvController picks;
  final TextEditingController company;
  final TextEditingController street;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s4,
    children: [
      const AppText('Bạn tham gia với tư cách', strong: true),
      Wrap(
        spacing: AppSpace.s2,
        runSpacing: AppSpace.s2,
        children: [
          for (final (team, label) in [(false, 'Cá nhân'), (true, 'Tổ đội')])
            AppFilterChip(
              label: label,
              selected: picks.team == team,
              onTap: () {
                if (enabled) picks.setTeam(team);
              },
            ),
        ],
      ),
      if (picks.team) ...[
        AppTextField(
          label: 'Tên tổ đội / công ty',
          controller: company,
          placeholder: 'Tổ đội anh Tâm',
          maxLength: 200,
        ),
        const Row(
          children: [
            Expanded(child: AppText('Hạng mục thực hiện', strong: true)),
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
                selected: picks.isPicked(c),
                onTap: () {
                  if (enabled) picks.toggleCategory(c);
                },
              ),
          ],
        ),
      ],
      const AppText('Khu vực', strong: true),
      if (picks.divisionError.isNotEmpty) ...[
        AppAlert(picks.divisionError, tone: AppStatusTone.bad),
        AppLinkButton(
          label: 'Tải lại danh sách tỉnh',
          onPressed: () => unawaited(picks.loadDivisions()),
        ),
      ],
      AppSelectField(
        label: 'Tỉnh / Thành phố',
        options: picks.provinceNames,
        value: picks.province,
        placeholder: picks.loadingDivisions
            ? 'Đang tải danh sách tỉnh'
            : 'Chọn tỉnh / thành phố',
        enabled: enabled && picks.divisions.isNotEmpty,
        onChanged: picks.setProvince,
      ),
      AppSelectField(
        label: 'Phường / Xã',
        options: picks.wardNames,
        value: picks.ward,
        placeholder: picks.province.isEmpty ? 'Chọn tỉnh trước' : 'Chọn phường',
        enabled: enabled && picks.province.isNotEmpty,
        onChanged: picks.setWard,
      ),
      AppTextField(
        label: 'Số nhà, tên đường',
        controller: street,
        placeholder: 'VD: 12 Nguyễn Huệ',
        maxLength: 200,
      ),
    ],
  );
}
