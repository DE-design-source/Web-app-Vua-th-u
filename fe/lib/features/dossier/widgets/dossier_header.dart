import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Đầu trang chi tiết: mã, trạng thái, địa chỉ, giai đoạn và số tầng.
class DossierHeader extends StatelessWidget {
  const DossierHeader({
    super.key,
    required this.detail,
    required this.config,
    required this.stage,
  });

  final DossierDetailModel detail;
  final AppConfigModel config;

  /// Giai đoạn đang chọn trong biểu mẫu (có thể chưa lưu).
  final String stage;

  @override
  Widget build(BuildContext context) {
    final dossier = detail.dossier;
    final status = config.status(dossier.status);
    final floors = detail.fields.floors;
    final province = detail.provinceName;
    final hasFloors = floors != null && floors > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s2,
      children: [
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppText(dossier.code, tone: AppTone.muted, strong: true),
            AppPill(status.label, tone: AppStatusTone.of(status.tone)),
            if (dossier.aiReading)
              const AppPill(
                'AI đang đọc ảnh',
                icon: AppIcons.sparkle,
                tone: AppStatusTone.wait,
              )
            else if (detail.clean && detail.validPhotos > 0)
              const AppPill(
                'AI đã xác minh',
                icon: AppIcons.shield,
                tone: AppStatusTone.ok,
              ),
          ],
        ),
        AppText(
          dossier.address.isEmpty
              ? 'Chưa có địa chỉ công trình'
              : dossier.address,
          size: AppTextSize.display,
          tone: dossier.address.isEmpty ? AppTone.subtle : AppTone.normal,
          bold: true,
        ),
        if (stage.isNotEmpty || province.isNotEmpty || hasFloors)
          Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s1,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (stage.isNotEmpty)
                AppPill(stage, icon: AppIcons.stage, tone: AppStatusTone.done),
              if (province.isNotEmpty) ...[
                Icon(
                  AppIcons.place,
                  size: AppSize.icon,
                  color: toneColor(context, AppTone.accent),
                ),
                AppText(province, tone: AppTone.muted),
              ],
              if (hasFloors) AppText('· $floors tầng', tone: AppTone.muted),
            ],
          ),
      ],
    );
  }
}
