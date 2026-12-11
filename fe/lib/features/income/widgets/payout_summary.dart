import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_money_card.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ tiền đầu trang phiếu chi, như app cũ: "BẠN ĐÃ NHẬN", số tiền, thông tin chuyển khoản.
class PayoutSummary extends StatelessWidget {
  const PayoutSummary(this.data, {super.key});

  final PayoutDetailModel data;

  @override
  Widget build(BuildContext context) {
    final payout = data.payout;
    final adjustments = data.adjustments.length;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          const Row(
            children: [
              Expanded(
                child: AppText(
                  'BẠN ĐÃ NHẬN',
                  size: AppTextSize.caption,
                  tone: AppTone.muted,
                  strong: true,
                ),
              ),
              AppPill(
                'Đã chuyển khoản',
                icon: AppIcons.done,
                tone: AppStatusTone.ok,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                formatMoney(data.total),
                size: AppTextSize.display,
                bold: true,
              ),
              AppText(
                '${data.dossiers.length} hồ sơ'
                '${adjustments > 0 ? ' · $adjustments khoản thưởng/trừ' : ''}',
                tone: AppTone.muted,
              ),
            ],
          ),
          AppCellGrid(
            columns: 1,
            cells: [AppCell('Tài khoản nhận', _or(payout.bank))],
          ),
          AppCellGrid(
            cells: [
              AppCell(
                'Mã giao dịch',
                payout.ref.isNotEmpty ? payout.ref : 'Không ghi',
              ),
              AppCell('Kế toán chuyển', _or(payout.byName)),
            ],
          ),
        ],
      ),
    );
  }

  static String _or(String value) => value.isNotEmpty ? value : '—';
}
