import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/widgets/home_project_row.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Dòng phụ: giai đoạn · tỉnh · ngày chụp · số ảnh.
String siteFacts(NtSite site) {
  final at = site.at;
  return [
    site.stage,
    site.provinceName,
    if (at != null) 'chụp ${formatDate(at).substring(0, 5)}',
    '${site.photos} ảnh',
  ].where((x) => x.isNotEmpty).join(' · ');
}

/// Mở chi tiết công trình Vua Thầu ghi nhận; [onClosed] chạy khi trang chi tiết đóng.
Future<void> openSite(
  BuildContext context,
  NtSite site, {
  VoidCallback? onClosed,
}) async {
  await Navigator.pushNamed<Object?>(
    context,
    AppRoutes.ntSite(site.id),
    arguments: site,
  );
  onClosed?.call();
}

/// Một công trình CTV đã chụp (bảng hiệu ghi SĐT nhà thầu); bấm để xem chi tiết, nút Nhận để chụp nhật ký.
class HomeSiteRow extends StatelessWidget {
  const HomeSiteRow({
    super.key,
    required this.site,
    required this.cover,
    required this.busy,
    required this.onClaim,
    this.onClosed,
  });

  final NtSite site;
  final AppPhotoSource? cover;

  /// Đang nhận công trình này.
  final bool busy;

  /// Null khi đang nhận công trình khác.
  final VoidCallback? onClaim;

  /// Trang chi tiết vừa đóng (có thể đã nhận và chụp): tải lại.
  final VoidCallback? onClosed;

  @override
  Widget build(BuildContext context) {
    final address = site.address.isNotEmpty ? site.address : 'Công trình';
    return AppCard(
      onTap: () => openSite(context, site, onClosed: onClosed),
      child: Row(
        spacing: AppSpace.s3,
        children: [
          HomeThumb(source: cover, label: 'Ảnh công trình $address'),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s1,
              children: [
                AppText(address, bold: true, maxLines: 2),
                AppText(
                  siteFacts(site),
                  size: AppTextSize.small,
                  tone: AppTone.muted,
                  maxLines: 1,
                ),
                const AppPill('Vua Thầu ghi nhận', tone: AppStatusTone.done),
              ],
            ),
          ),
          Semantics(
            label: 'Nhận và chụp nhật ký: $address',
            excludeSemantics: true,
            button: true,
            child: AppButton(
              label: 'Nhận',
              icon: AppIcons.camera,
              variant: AppButtonVariant.accent,
              expand: false,
              loading: busy,
              onPressed: onClaim,
            ),
          ),
        ],
      ),
    );
  }
}
