import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tài khoản nhận tiền: bấm để xem chi tiết; chưa có thì mở trang thêm.
class AccountBankTile extends StatelessWidget {
  const AccountBankTile({super.key, required this.bank});

  final BankModel? bank;

  @override
  Widget build(BuildContext context) {
    final b = bank;
    if (b == null) {
      return AppListTile(
        leading: AppIcons.bank,
        title: 'Thêm tài khoản nhận tiền',
        subtitle: 'Cần có để nhận tiền nghiệm thu',
        onTap: () => Navigator.pushNamed(context, AppRoutes.bank),
      );
    }
    return AppExpandTile(
      icon: AppIcons.bank,
      title: 'Tài khoản nhận tiền',
      subtitle: '${b.name} · ${b.number}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s4,
          children: [
            _Field('Ngân hàng', b.name),
            _Field('Số tài khoản', b.number),
            _Field('Chủ tài khoản', b.owner),
            const AppText(
              'Muốn đổi tài khoản nhận tiền, liên hệ admin Vua Thầu để đổi '
              'giúp. App không cho tự đổi để tránh người khác đổi sang tài '
              'khoản của họ.',
              size: AppTextSize.small,
              tone: AppTone.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label, size: AppTextSize.caption, strong: true),
      AppText(value, size: AppTextSize.large),
    ],
  );
}
