import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/widgets/account_initials.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "Gửi cho": chủ nhà đã có SĐT Zalo thì hiện thẻ (bấm Đổi), chưa có thì hai ô nhập.
class AccountReportOwner extends StatelessWidget {
  const AccountReportOwner({
    super.key,
    required this.name,
    required this.phone,
    required this.editing,
    required this.phoneError,
    required this.onEdit,
    required this.onPhoneChanged,
  });

  final TextEditingController name;
  final TextEditingController phone;
  final bool editing;
  final String phoneError;
  final VoidCallback onEdit;
  final ValueChanged<String> onPhoneChanged;

  @override
  Widget build(BuildContext context) {
    final p = zaloPhone(phone.text);
    if (!editing && p != null) {
      final n = name.text.trim();
      return AppCard(
        child: Row(
          spacing: AppSpace.s3,
          children: [
            AccountInitials(initials(n.isEmpty ? 'Chủ nhà' : n)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    n.isEmpty ? 'Chủ nhà' : '$n · Chủ nhà',
                    strong: true,
                    maxLines: 1,
                  ),
                  AppText(
                    'Zalo ${prettyPhone(p)}',
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                  ),
                ],
              ),
            ),
            AppLinkButton(label: 'Đổi', onPressed: onEdit),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        AppTextField(
          label: 'Tên chủ nhà',
          controller: name,
          placeholder: 'VD: Anh Hưng',
        ),
        AppTextField(
          label: 'SĐT Zalo của chủ nhà',
          controller: phone,
          placeholder: '0912 345 678',
          keyboardType: TextInputType.phone,
          error: phoneError.isEmpty ? null : phoneError,
          hint: 'Có SĐT: bấm nút dưới là mở chat Zalo với chủ nhà. Chỉ lưu trên máy này.',
          onChanged: onPhoneChanged,
        ),
      ],
    );
  }
}
