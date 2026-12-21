import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/dossier/dossier_amount.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_detail_extra_chip.dart';
import 'package:buildmap/shared/ui/app_detail_steps.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_money_card.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_progress.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "Tiến độ thi công": các mốc giai đoạn, giai đoạn hiện tại và tiếp theo.
class DossierStageTrack extends StatelessWidget {
  const DossierStageTrack({
    super.key,
    required this.stage,
    required this.stages,
    this.onOpenLog,
  });

  final String stage;
  final List<String> stages;

  /// Mở ảnh nhật ký của giai đoạn; null khi hồ sơ chưa có ảnh.
  final VoidCallback? onOpenLog;

  @override
  Widget build(BuildContext context) {
    final open = onOpenLog;
    final current = stages.indexOf(stage) + 1;
    final next = current < stages.length ? stages[current] : '';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Row(
            children: [
              const Expanded(
                child: AppText(
                  'Tiến độ thi công',
                  size: AppTextSize.large,
                  strong: true,
                ),
              ),
              AppText(
                'Mốc $current/${stages.length}',
                size: AppTextSize.small,
                tone: AppTone.muted,
                strong: true,
              ),
            ],
          ),
          AppStageTrack(total: stages.length, current: current),
          Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s1,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppText(stage, size: AppTextSize.large, strong: true),
              const AppPill('Đang thi công', tone: AppStatusTone.done),
            ],
          ),
          if (next.isNotEmpty)
            AppText(
              'Tiếp theo: $next',
              size: AppTextSize.small,
              tone: AppTone.muted,
            ),
          if (open != null) ...[
            Divider(height: AppSpace.s2, color: AppColors.of(context).border),
            const AppText(
              'Xem ảnh nhật ký công trình',
              size: AppTextSize.caption,
              strong: true,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppOutlineChip(
                label: '$current. $stage · 1 bộ',
                onTap: open,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tiền dự kiến của hồ sơ theo số ảnh đạt và video.
class DossierEstimate extends StatelessWidget {
  const DossierEstimate({
    super.key,
    required this.detail,
    required this.config,
    this.onPrice,
  });

  final DossierDetailModel detail;
  final AppConfigModel config;

  /// Bấm số tiền: mở bảng cách tính.
  final VoidCallback? onPrice;

  @override
  Widget build(BuildContext context) {
    final min = config.minPhotos;
    final hasVideo = detail.videos.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        AppCellGrid(
          header: AppCell('Tiền dự kiến', formatMoney(detail.shownAmount)),
          onHeaderTap: onPrice,
          columns: 3,
          cells: [
            AppCell('Ảnh đạt', '${detail.validPhotos} / $min'),
            AppCell('$min ảnh', formatMoney(config.priceMin)),
            AppCell('${min + 1}+ ảnh', formatMoney(config.priceMore)),
            AppCell(
              'Thưởng video',
              '+${formatMoney(config.videoBonus)} '
                  '(${hasVideo ? 'đã có video' : 'chưa có video'})',
            ),
          ],
        ),
        AppSegmentBar(total: min + 1, filled: detail.validPhotos),
      ],
    );
  }
}
