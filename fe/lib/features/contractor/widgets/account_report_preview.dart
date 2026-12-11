import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/company_name.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Xem trước báo cáo đúng như chủ nhà sẽ thấy: ảnh bìa, hạng mục, số ảnh, GPS, link.
class AccountReportPreview extends StatelessWidget {
  const AccountReportPreview({
    super.key,
    required this.report,
    required this.photoUrls,
    required this.categories,
    required this.url,
    required this.onCopy,
    required this.onOpen,
  });

  final NtPublicReport report;

  /// Link đầy đủ của ảnh nhỏ.
  final List<String> photoUrls;
  final List<String> categories;
  final String url;
  final VoidCallback onCopy;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final r = report;
    final day = formatDate(r.takenAt);
    final company = r.company.isNotEmpty
        ? displayCompanyName(r.company).toUpperCase()
        : 'NHÀ THẦU';
    final thumbs = photoUrls.skip(1).take(4).toList();
    final hidden = photoUrls.length - 1 - thumbs.length;
    return AppCard(
      padded: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (photoUrls.isEmpty)
                  ColoredBox(color: c.brand)
                else
                  AppPhoto(source: AppPhotoSource(photoUrls.first, const {})),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ColoredBox(
                    color: c.overlay,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.s3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            '$company · NHẬT KÝ THI CÔNG',
                            size: AppTextSize.caption,
                            tone: AppTone.accent,
                            bold: true,
                            maxLines: 1,
                          ),
                          AppText(
                            '${r.project} · ${day.substring(0, 5)}',
                            size: AppTextSize.large,
                            tone: AppTone.onBrand,
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s2,
              children: [
                Wrap(
                  spacing: AppSpace.s2,
                  runSpacing: AppSpace.s2,
                  children: [
                    for (final cat in categories)
                      AppPill(cat, tone: AppStatusTone.done),
                    AppPill(
                      '${photoUrls.length} ảnh'
                      '${r.videos > 0 ? ' · ${r.videos} video' : ''}',
                    ),
                    if (r.gps)
                      const AppPill(
                        'Xác minh GPS & giờ chụp',
                        tone: AppStatusTone.ok,
                        icon: AppIcons.done,
                      ),
                  ],
                ),
                if (thumbs.isNotEmpty)
                  Row(
                    spacing: AppSpace.s1,
                    children: [
                      for (final (i, u) in thumbs.indexed)
                        Expanded(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  AppPhoto(source: AppPhotoSource(u, const {})),
                                  if (i == 3 && hidden > 0)
                                    ColoredBox(
                                      color: c.overlay,
                                      child: Center(
                                        child: AppText(
                                          '+$hidden',
                                          tone: AppTone.onBrand,
                                          bold: true,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      for (var k = thumbs.length; k < 4; k++)
                        const Expanded(child: SizedBox.shrink()),
                    ],
                  ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: ColoredBox(
                    color: c.surfaceAlt,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSpace.s3,
                      ),
                      child: _LinkRow(url: url, onCopy: onCopy, onOpen: onOpen),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Hàng link báo cáo trên nền xám: link, nút chép, chữ "Xem" xanh.
class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.url,
    required this.onCopy,
    required this.onOpen,
  });

  final String url;
  final VoidCallback onCopy;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.s1,
    children: [
      Icon(
        AccountIcons.link,
        size: AppFont.md,
        color: AppColors.of(context).textMuted,
      ),
      Expanded(
        child: AppText(
          url.replaceFirst(RegExp(r'^https?://'), ''),
          size: AppTextSize.small,
          tone: AppTone.muted,
          maxLines: 1,
        ),
      ),
      AppIconButton(
        icon: AccountIcons.copy,
        label: 'Chép link báo cáo',
        onPressed: onCopy,
      ),
      Semantics(
        button: true,
        child: InkWell(
          onTap: onOpen,
          child: const Padding(
            padding: EdgeInsets.all(AppSpace.s3),
            child: AppText(
              'Xem',
              size: AppTextSize.small,
              tone: AppTone.link,
              bold: true,
            ),
          ),
        ),
      ),
    ],
  );
}
