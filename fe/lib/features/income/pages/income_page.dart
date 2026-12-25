import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/income/income_controller.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/features/income/widgets/adjustment_list.dart';
import 'package:buildmap/features/income/widgets/income_bank_footer.dart';
import 'package:buildmap/features/income/widgets/payout_history.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_money_card.dart';
import 'package:material_ui/material_ui.dart';

class IncomePage extends StatefulWidget {
  const IncomePage({super.key, required this.controller, required this.config});

  final IncomeController<IncomeModel> controller;
  final AppConfigModel config;

  @override
  State<IncomePage> createState() => _IncomePageState();
}

class _IncomePageState extends State<IncomePage> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.load());
  }

  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  Future<void> _onAddBank() async {
    await Navigator.pushNamed(context, AppRoutes.bank);
    if (mounted) await widget.controller.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Thu nhập',
    subtitle: 'Tiền nghiệm thu của bạn',
    body: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final data = controller.data;
        if (controller.loading) return const AppLoading();
        if (data == null) {
          return AppEmptyState.error(
            controller.error,
            onRetry: controller.load,
          );
        }
        return _IncomeBody(
          data: data,
          error: controller.error,
          payMin: widget.config.payMin,
          onRefresh: controller.load,
          onAddBank: _onAddBank,
        );
      },
    ),
  );
}

class _IncomeBody extends StatelessWidget {
  const _IncomeBody({
    required this.data,
    required this.error,
    required this.payMin,
    required this.onRefresh,
    required this.onAddBank,
  });

  final IncomeModel data;
  final String error;
  final int payMin;
  final Future<void> Function() onRefresh;
  final VoidCallback onAddBank;

  @override
  Widget build(BuildContext context) {
    final money = data.money;
    final missing = payMin - money.approved;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          if (error.isNotEmpty) ...[
            AppAlert(error, tone: AppStatusTone.bad),
            const SizedBox(height: AppSpace.s4),
          ],
          AppMoneyCard(
            paid: money.paid,
            owed: money.owed,
            reviewing: money.reviewing,
            approved: money.approved,
            payMin: payMin,
            note: missing > 0 && money.owed > 0
                ? 'Cần thêm $missing hồ sơ được duyệt để nhận '
                      '${formatMoney(money.owed)} trở lên.'
                : missing > 0
                ? 'Cần thêm $missing hồ sơ được duyệt nữa là kế toán '
                      'chuyển khoản.'
                : 'Đủ $payMin hồ sơ đã duyệt, kế toán sẽ chuyển khoản sớm.',
            footer: IncomeBankFooter(bank: data.bank, onAdd: onAddBank),
          ),
          const SizedBox(height: AppSpace.s3),
          AppButton(
            label: 'Hỏi về chuyển tiền',
            icon: AppIcons.chat,
            variant: AppButtonVariant.secondary,
            onPressed: () => unawaited(
              Navigator.pushNamed(context, AppRoutes.supportAsk('tien')),
            ),
          ),
          if (data.adjustments.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s4),
            AdjustmentList(
              title: 'Thưởng, trừ chưa trả',
              items: data.adjustments,
            ),
          ],
          const SizedBox(height: AppSpace.s6),
          PayoutHistory(payouts: data.payouts, payMin: payMin),
        ],
      ),
    );
  }
}
