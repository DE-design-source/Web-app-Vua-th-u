import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/income/income_controller.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/features/income/widgets/adjustment_list.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_money_card.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

class PayoutPage extends StatefulWidget {
  const PayoutPage({super.key, required this.controller});

  final IncomeController<PayoutDetailModel> controller;

  @override
  State<PayoutPage> createState() => _PayoutPageState();
}

class _PayoutPageState extends State<PayoutPage> {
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

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Phiếu chi',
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
        return ListView(
          padding: const EdgeInsets.all(AppSpace.s4),
          children: [
            AppCellGrid(
              cells: [
                AppCell('Tổng tiền', formatMoney(data.total)),
                AppCell('Ngày', formatDate(data.payout.createdAt)),
                if (data.payout.ref.isNotEmpty)
                  AppCell('Mã giao dịch', data.payout.ref),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            AppCard(
              title: 'Hồ sơ (${data.dossiers.length})',
              child: Column(
                children: [
                  for (final dossier in data.dossiers)
                    AppListTile(
                      title: dossier.code,
                      subtitle: dossier.address,
                      trailing: AppText(
                        formatMoney(dossier.amount),
                        tone: AppTone.success,
                        strong: true,
                      ),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.dossier(dossier.id),
                      ),
                    ),
                ],
              ),
            ),
            if (data.adjustments.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s4),
              AdjustmentList(title: 'Thưởng, trừ', items: data.adjustments),
            ],
          ],
        );
      },
    ),
  );
}
