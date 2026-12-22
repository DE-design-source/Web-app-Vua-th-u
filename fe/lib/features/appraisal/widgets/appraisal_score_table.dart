import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_model.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bảng chấm: mỗi tiêu chí 1..[AppraisalModel.maxStars] sao; bấm lại sao đang chọn là bỏ chấm.
class AppraisalScoreTable extends StatelessWidget {
  const AppraisalScoreTable({
    super.key,
    required this.criteria,
    required this.maxStars,
    required this.scores,
    required this.score,
    required this.onRate,
    this.na = const {},
  });

  final List<AppraisalCriterionModel> criteria;
  final int maxStars;
  final Map<String, int> scores;

  /// Tiêu chí không áp dụng: hiện xám "Không áp dụng", không có sao.
  final Set<String> na;

  /// Điểm trung bình, vd "3,2/4".
  final String score;

  /// null: đang lưu, khoá các sao.
  final void Function(String key, int star)? onRate;

  @override
  Widget build(BuildContext context) => AppCard(
    title: 'Chấm điểm',
    trailing: AppText(score, tone: AppTone.primary, strong: true),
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
            notApplicable: na.contains(c.key),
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
    this.notApplicable = false,
  });

  /// Không áp dụng cho hồ sơ này (slide 23): tên xám + nhãn "Không áp dụng", không chấm.
  final bool notApplicable;

  final int number;
  final AppraisalCriterionModel criterion;
  final int maxStars;
  final int value;
  final void Function(String key, int star)? onRate;

  @override
  Widget build(BuildContext context) {
    final rate = onRate;
    final c = AppColors.of(context);
    if (notApplicable) {
      return Row(
        spacing: AppSpace.s2,
        children: [
          Expanded(
            child: AppText('$number. ${criterion.label}', tone: AppTone.subtle),
          ),
          const AppPill('Không áp dụng'),
        ],
      );
    }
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
