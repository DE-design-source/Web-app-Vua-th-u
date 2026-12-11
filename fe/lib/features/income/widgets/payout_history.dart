import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "Lịch sử nhận tiền": các phiếu chi, hoặc trạng thái chưa nhận lần nào.
class PayoutHistory extends StatelessWidget {
  const PayoutHistory({super.key, required this.payouts, required this.payMin});

  final List<PayoutModel> payouts;
  final int payMin;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s2,
    children: [
      AppSectionHeader(
        'Lịch sử nhận tiền',
        trailing: payouts.isEmpty ? null : '${payouts.length} lần',
      ),
      if (payouts.isEmpty)
        AppEmptyState(
          icon: AppIcons.income,
          title: 'Chưa nhận lần nào',
          message:
              'Khi có đủ $payMin hồ sơ được duyệt, kế toán sẽ chuyển khoản '
              'và lịch sử hiện ở đây.',
        )
      else
        for (final payout in payouts)
          AppListTile(
            leading: AppIcons.payout,
            title: formatDate(payout.createdAt),
            subtitle:
                '${payout.code} · ${payout.dossierCount} hồ sơ'
                '${payout.ref.isNotEmpty ? ' · GD ${payout.ref}' : ''}',
            trailing: AppText(
              '+${formatMoney(payout.total)}',
              tone: AppTone.success,
              strong: true,
            ),
            onTap: () =>
                Navigator.pushNamed(context, AppRoutes.payout(payout.id)),
          ),
    ],
  );
}
