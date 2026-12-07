import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/widgets/log_photos.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nội dung chi tiết công trình Vua Thầu ghi nhận: địa chỉ, ảnh CTV chụp, thông tin công trình.
class SiteDetailBody extends StatelessWidget {
  const SiteDetailBody({
    super.key,
    required this.detail,
    required this.photos,
    required this.onOpen,
    required this.onMap,
  });

  final NtSiteDetail detail;
  final List<AppPhotoSource> photos;
  final ValueChanged<int> onOpen;

  /// Mở Google Maps; chỉ hiện khi công trình có toạ độ.
  final VoidCallback onMap;

  @override
  Widget build(BuildContext context) {
    final d = detail;
    final at = d.at;
    final meta = [
      d.provinceName,
      d.stage,
      if (at != null) 'chụp ${formatDate(at)}',
    ].where((x) => x.isNotEmpty).join(' · ');
    final floors = d.floors;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        AppText(
          d.address.isNotEmpty ? d.address : 'Công trình',
          size: AppTextSize.large,
          bold: true,
        ),
        if (meta.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s1),
            child: AppText(meta, size: AppTextSize.small, tone: AppTone.muted),
          ),
        const Padding(
          padding: EdgeInsets.only(top: AppSpace.s2),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppPill('Vua Thầu ghi nhận', tone: AppStatusTone.done),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        if (photos.isEmpty)
          const AppText('Chưa có ảnh.', tone: AppTone.muted)
        else
          LogMosaic(photos: photos, onOpen: onOpen),
        const SizedBox(height: AppSpace.s6),
        const AppSectionHeader('Thông tin công trình'),
        _SiteFact(label: 'Địa chỉ', value: d.address),
        _SiteFact(label: 'Tỉnh, thành', value: d.provinceName),
        _SiteFact(label: 'Giai đoạn', value: d.stage),
        _SiteFact(label: 'Số tầng', value: floors == null ? '' : '$floors'),
        _SiteFact(label: 'Nhà thầu', value: d.contractor),
        if (d.hasLocation)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s4),
            child: AppButton(
              label: 'Xem trên Google Maps',
              icon: AppIcons.place,
              variant: AppButtonVariant.secondary,
              onPressed: onMap,
            ),
          ),
      ],
    );
  }
}

/// Một dòng "nhãn: giá trị"; trống thì hiện "-".
class _SiteFact extends StatelessWidget {
  const _SiteFact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s3,
      children: [
        Expanded(flex: 2, child: AppText(label, tone: AppTone.muted)),
        Expanded(flex: 3, child: AppText(value.isEmpty ? '-' : value)),
      ],
    ),
  );
}
