import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_model.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bảng chấm: mỗi tiêu chí 1..[AppraisalModel.maxStars] sao; bấm lại sao đang chọn là bỏ chấm.
class AppraisalScoreTable extends StatelessWidget {
  const AppraisalScoreTable({
    super.key,
    required this.criteria,
    required this.maxStars,
    required this.scores,
    required this.total,
    required this.maxTotal,
    required this.onRate,
  });

  final List<AppraisalCriterionModel> criteria;
  final int maxStars;
  final Map<String, int> scores;
  final int total;
  final int maxTotal;

  /// null: đang lưu, khoá các sao.
  final void Function(String key, int star)? onRate;

  @override
  Widget build(BuildContext context) => AppCard(
    title: 'Chấm điểm',
    trailing: AppText(
      '$total/$maxTotal sao',
      tone: AppTone.primary,
      strong: true,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const AppText(
          'Bấm lại sao đang chọn để bỏ chấm tiêu chí đó.',
          size: AppTextSize.small,
          tone: AppTone.muted,
        ),
        for (final (i, c) in criteria.indexed)
          AppraisalCriterionRow(
            number: i + 1,
            criterion: c,
            maxStars: maxStars,
            value: scores[c.key] ?? 0,
            onRate: onRate,
          ),
      ],
    ),
  );
}

/// Một tiêu chí: tên, số sao đã chấm, hàng sao bấm được.
class AppraisalCriterionRow extends StatelessWidget {
  const AppraisalCriterionRow({
    super.key,
    required this.number,
    required this.criterion,
    required this.maxStars,
    required this.value,
    required this.onRate,
  });

  final int number;
  final AppraisalCriterionModel criterion;
  final int maxStars;
  final int value;
  final void Function(String key, int star)? onRate;

  @override
  Widget build(BuildContext context) {
    final rate = onRate;
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: AppSpace.s2,
          children: [
            Expanded(
              child: AppText('$number. ${criterion.label}', strong: true),
            ),
            AppText(
              value == 0 ? 'Chưa chấm' : '$value/$maxStars',
              size: AppTextSize.small,
              tone: value == 0 ? AppTone.subtle : AppTone.normal,
              strong: value > 0,
            ),
          ],
        ),
        Row(
          children: [
            for (var star = 1; star <= maxStars; star++)
              AppIconButton(
                icon: star <= value ? AppIcons.star : AppIcons.starEmpty,
                label: star == value
                    ? 'Bỏ chấm ${criterion.label}'
                    : '$star sao cho ${criterion.label}',
                color: c.accent,
                onPressed: rate == null
                    ? null
                    : () => rate(criterion.key, star),
              ),
          ],
        ),
      ],
    );
  }
}
