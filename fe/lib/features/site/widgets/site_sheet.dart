import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tóm tắt một công trình của tôi; trả về true khi bấm mở hồ sơ.
class SiteSheet extends StatelessWidget {
  const SiteSheet({
    super.key,
    required this.site,
    required this.status,
    required this.me,
  });

  final MySiteModel site;
  final StatusInfo status;
  final DevicePosition? me;

  @override
  Widget build(BuildContext context) {
    final here = me;
    final distance = here == null
        ? ''
        : ' · cách ${formatDistance(distanceMeters(here.lat, here.lng, site.lat, site.lng))}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s3,
      children: [
        AppBadge(status.label, tone: AppStatusTone.of(status.tone)),
        AppText(
          site.address.isEmpty ? 'Chưa có địa chỉ' : site.address,
          size: AppTextSize.large,
          strong: true,
        ),
        AppText(
          'Chụp gần nhất ${formatDate(site.lastAt)}$distance',
          tone: AppTone.muted,
        ),
        if (!site.recent) const AppAlert('Công trình này đã tới lúc chụp lại.'),
        AppButton(
          label: 'Mở hồ sơ',
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
  }
}
