import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Ảnh của hồ sơ theo mã: link bản 640px và header đăng nhập.
typedef ReportPhotoSource = AppPhotoSource Function(int photoId);

/// Thẻ xem trước: ảnh bìa + tên công trình, giai đoạn, số ảnh, 4 ảnh nhỏ.
class CustomerReportPreview extends StatelessWidget {
  const CustomerReportPreview({
    super.key,
    required this.detail,
    required this.address,
    required this.day,
    required this.photo,
  });

  final DossierDetailModel detail;
  final String address;

  /// "11/12"
  final String day;
  final ReportPhotoSource photo;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final photos = detail.photos;
    final street = address.split(',').first.trim();
    final stage = detail.fields.stage;
    final verified =
        photos.isNotEmpty &&
        photos.every((p) => p.takenAt != null && p.address.isNotEmpty);
    return AppCard(
      padded: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (photos.isEmpty)
                  ColoredBox(
                    color: c.surfaceAlt,
                    child: Icon(AppIcons.image, color: c.textSubtle),
                  )
                else
                  AppPhoto(source: photo(photos.first.id)),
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
                          const AppText(
                            'VUA THẦU MAP · BÁO CÁO CÔNG TRÌNH',
                            size: AppTextSize.caption,
                            tone: AppTone.accent,
                            bold: true,
                            maxLines: 1,
                          ),
                          AppText(
                            '${street.isNotEmpty ? street : 'Công trình'} · $day',
                            size: AppTextSize.large,
                            tone: AppTone.onBrand,
                            bold: true,
                            maxLines: 2,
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
              spacing: AppSpace.s3,
              children: [
                Wrap(
                  spacing: AppSpace.s2,
                  runSpacing: AppSpace.s2,
                  children: [
                    if (stage.isNotEmpty)
                      AppPill(stage, tone: AppStatusTone.done),
                    AppPill('${photos.length} ảnh'),
                    if (verified)
                      const AppPill(
                        'Có GPS & giờ chụp',
                        tone: AppStatusTone.ok,
                        icon: AppIcons.done,
                      ),
                  ],
                ),
                if (photos.length > 1)
                  _Thumbs(ids: [for (final p in photos) p.id], photo: photo),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 4 ảnh nhỏ đầu tiên; ô thứ tư phủ "+N" khi còn ảnh.
class _Thumbs extends StatelessWidget {
  const _Thumbs({required this.ids, required this.photo});

  final List<int> ids;
  final ReportPhotoSource photo;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      spacing: AppSpace.s2,
      children: [
        for (var k = 0; k < 4; k++)
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: k >= ids.length
                  ? const SizedBox.shrink()
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AppPhoto(
                            source: photo(ids[k]),
                            label: 'Ảnh ${k + 1}',
                          ),
                          if (k == 3 && ids.length > 4)
                            ColoredBox(
                              color: c.overlay,
                              child: Center(
                                child: AppText(
                                  '+${ids.length - 4}',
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
      ],
    );
  }
}
