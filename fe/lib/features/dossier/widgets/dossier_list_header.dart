import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_list_controller.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_money_card.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

/// Đầu trang Hồ sơ: thẻ tiền, lời nhắc hồ sơ cần xử lý, các tab lọc.
class DossierListHeader extends StatelessWidget {
  const DossierListHeader({
    super.key,
    required this.controller,
    required this.payMin,
    required this.onIncome,
  });

  final DossierListController controller;
  final int payMin;
  final VoidCallback onIncome;

  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    if (summary == null) return const SizedBox.shrink();
    final money = summary.money;
    final left = payMin - money.approved;
    final count =
        summary.tabs.where((t) => t.key.isEmpty).firstOrNull?.count ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        AppMoneyCard(
          paid: money.paid,
          owed: money.owed,
          reviewing: money.reviewing,
          approved: money.approved,
          payMin: payMin,
          note: left > 0
              ? 'Còn $left hồ sơ được duyệt nữa là kế toán chuyển khoản.'
              : 'Đủ ${money.approved} hồ sơ đã duyệt, kế toán sẽ chuyển khoản sớm.',
          onHistory: onIncome,
        ),
        if (summary.todo > 0)
          AppCallout(
            title: '${summary.todo} hồ sơ cần bạn xử lý',
            message: 'Bổ sung theo phản hồi rồi gửi lại.',
            onTap: () => unawaited(controller.selectTab('todo')),
          ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s2),
          child: AppSectionHeader('Hồ sơ của bạn', trailing: '$count hồ sơ'),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: AppSpace.s2,
            children: [
              for (final tab in summary.tabs)
                if (_alwaysShown.contains(tab.key) ||
                    tab.count > 0 ||
                    tab.key == controller.tab)
                  AppFilterChip(
                    label: tab.label,
                    count: tab.count,
                    selected: tab.key == controller.tab,
                    onTap: () => unawaited(controller.selectTab(tab.key)),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tab luôn hiện kể cả khi 0 hồ sơ: Tất cả, Đang duyệt, Đã duyệt.
const _alwaysShown = {'', 'reviewing', 'approved'};
