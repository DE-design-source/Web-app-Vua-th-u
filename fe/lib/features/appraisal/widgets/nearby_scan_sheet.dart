import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_nearby_controller.dart';
import 'package:buildmap/features/appraisal/appraisal_nearby_format.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:buildmap/features/appraisal/widgets/nearby_row.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bảng "Quét công trình gần đây": chọn bán kính, quét, lọc theo phiếu, danh sách gần nhất trước.
class NearbyScanSheet extends StatelessWidget {
  const NearbyScanSheet({
    super.key,
    required this.controller,
    required this.coverOf,
    required this.maxHeight,
  });

  final AppraisalNearbyController controller;
  final AppPhotoSource? Function(AppraisalProjectModel project) coverOf;

  /// Bảng cao nhất bằng này, danh sách cuộn bên trong.
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scanning = c.phase == NearbyPhase.scanning;
    final listed = c.hasScanned && !scanning && c.error.isEmpty;
    final accuracy = c.position?.accuracy.round() ?? 0;
    final title = scanning
        ? 'Đang quét…'
        : listed
        ? '${c.items.length} công trình trong ${c.radiusLabel}'
        : 'Quét công trình gần đây';
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(title, size: AppTextSize.large, bold: true),
              AppText(
                listed ? 'Gần nhất trước' : 'Vị trí của bạn (±$accuracy m)',
                size: AppTextSize.small,
                tone: AppTone.muted,
              ),
            ],
          ),
          Row(
            spacing: AppSpace.s2,
            children: [
              for (final r in nearbyRadii)
                Expanded(
                  child: AppFilterChip(
                    label: formatNearbyDistance(r),
                    selected: r == c.radius,
                    soft: true,
                    onTap: () => unawaited(c.setRadius(r)),
                  ),
                ),
            ],
          ),
          if (c.hasScanned)
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (final f in AppraisalScoreFilter.values)
                  AppFilterChip(
                    label: f.label,
                    selected: f == c.filter,
                    onTap: () => unawaited(c.setFilter(f)),
                  ),
              ],
            ),
          if (c.error.isNotEmpty && !scanning)
            AppAlert(c.error, tone: AppStatusTone.bad),
          if (!listed)
            AppButton(
              label: scanning
                  ? 'Đang quét trong ${c.radiusLabel}'
                  : 'Quét công trình trong ${c.radiusLabel}',
              variant: AppButtonVariant.accent,
              loading: scanning,
              onPressed: scanning ? null : () => unawaited(c.scan()),
            )
          else if (c.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
              child: AppText(
                'Chưa có công trình trong ${c.radiusLabel}. '
                'Thử bán kính lớn hơn.',
                tone: AppTone.muted,
                align: TextAlign.center,
              ),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: c.items.length,
                itemBuilder: (context, i) {
                  final p = c.items[i];
                  final d = c.distanceTo(p);
                  return NearbyRow(
                    project: p,
                    cover: coverOf(p),
                    distance: d == null ? '' : formatNearbyDistance(d),
                    onTap: () => c.select(p.id),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
