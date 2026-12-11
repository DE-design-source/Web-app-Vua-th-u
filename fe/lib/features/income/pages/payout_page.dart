import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/income/income_controller.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/features/income/income_repository.dart';
import 'package:buildmap/features/income/widgets/adjustment_list.dart';
import 'package:buildmap/features/income/widgets/paid_dossier_list.dart';
import 'package:buildmap/features/income/widgets/payout_receipt.dart';
import 'package:buildmap/features/income/widgets/payout_summary.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

/// Một lần nhận tiền (`GET /batches/{id}`), như màn phiếu chi của app cũ.
class PayoutPage extends StatefulWidget {
  const PayoutPage({
    super.key,
    required this.controller,
    required this.repository,
  });

  final IncomeController<PayoutDetailModel> controller;

  /// Dựng link ảnh biên lai, ảnh bìa hồ sơ (kèm token).
  final IncomeRepository repository;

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
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final data = controller.data;
      return AppPage(
        title: data?.payout.code ?? 'Phiếu chi',
        subtitle: data == null ? null : formatDateTime(data.payout.createdAt),
        body: controller.loading
            ? const AppLoading()
            : data == null
            ? AppEmptyState.error(controller.error, onRetry: controller.load)
            : _PayoutBody(data: data, repository: widget.repository),
      );
    },
  );
}

class _PayoutBody extends StatelessWidget {
  const _PayoutBody({required this.data, required this.repository});

  final PayoutDetailModel data;
  final IncomeRepository repository;

  AppPhotoSource _source(String url) =>
      AppPhotoSource(url, repository.photoHeaders);

  @override
  Widget build(BuildContext context) {
    final payout = data.payout;
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        PayoutSummary(data),
        const SizedBox(height: AppSpace.s6),
        const AppSectionHeader('Ảnh biên lai'),
        const SizedBox(height: AppSpace.s2),
        PayoutReceipt(
          code: payout.code,
          source: payout.hasReceipt
              ? _source(repository.receiptUrl(payout.id, payout.receiptVersion))
              : null,
        ),
        if (data.adjustments.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s6),
          AdjustmentList(title: 'Thưởng / trừ', items: data.adjustments),
        ],
        const SizedBox(height: AppSpace.s6),
        AppSectionHeader(
          'Hồ sơ được trả lần này',
          trailing: '${data.dossiers.length} hồ sơ',
        ),
        const SizedBox(height: AppSpace.s2),
        if (data.dossiers.isNotEmpty)
          PaidDossierList(
            dossiers: data.dossiers,
            photo: (id) => _source(repository.photoUrl(id)),
          ),
      ],
    );
  }
}
