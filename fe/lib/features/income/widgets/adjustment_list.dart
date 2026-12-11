import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

class AdjustmentList extends StatelessWidget {
  const AdjustmentList({super.key, required this.title, required this.items});

  final String title;
  final List<AdjustmentModel> items;

  @override
  Widget build(BuildContext context) => AppCard(
    title: title,
    child: Column(
      children: [
        for (final item in items)
          AppListTile(
            title: item.note.isNotEmpty
                ? item.note
                : (item.amount > 0 ? 'Thưởng' : 'Trừ'),
            subtitle: formatDate(item.createdAt),
            trailing: AppText(
              '${item.amount > 0 ? '+' : ''}${formatMoney(item.amount)}',
              tone: item.amount > 0 ? AppTone.success : AppTone.danger,
              strong: true,
            ),
          ),
      ],
    ),
  );
}
