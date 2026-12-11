import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Phản hồi AI như app cũ: đang đọc ảnh, hoặc tóm tắt kết quả và từng điểm cần xem.
class DossierReview extends StatelessWidget {
  const DossierReview({
    super.key,
    required this.detail,
    required this.minPhotos,
  });

  final DossierDetailModel detail;
  final int minPhotos;

  @override
  Widget build(BuildContext context) {
    final photos = detail.photos.length;
    if (detail.dossier.aiReading) {
      return AppCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s3,
          children: [
            const SizedBox.square(
              dimension: AppSize.icon,
              child: CircularProgressIndicator(),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText('AI đang kiểm tra $photos ảnh…', strong: true),
                  const AppText(
                    'Đọc giờ chụp, địa chỉ, bảng hiệu nhà thầu. Trang tự cập '
                    'nhật, bạn cứ điền thông tin.',
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final editable = detail.editable;
    final fieldsTodo = detail.fieldsTodo;
    final clean = detail.clean;
    final valid = detail.validPhotos;
    final points = detail.issues.length + fieldsTodo.length;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s3,
            children: [
              AppIconBox(
                clean ? AppIcons.shield : AppIcons.sparkle,
                highlighted: clean,
                warm: !clean,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      clean
                          ? 'AI kiểm tra: tất cả đều đạt'
                          : 'AI phản hồi: $points điểm cần xem',
                      strong: true,
                    ),
                    AppText(
                      '$valid/$photos ảnh đạt · giờ chụp, vị trí, công trình, '
                      'ảnh trùng${detail.aiFailed ? ' · AI chưa đọc được chữ '
                                'trên ảnh lần này' : ''}',
                      size: AppTextSize.small,
                      tone: AppTone.muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          for (final issue in detail.issues)
            _Line(
              AppIcons.image,
              'Ảnh ${issue.index}: ${issue.problems.join('; ')}'
              '${editable ? ' — xoá và chụp lại' : ''}',
            ),
          if (editable && valid < minPhotos)
            _Line(
              AppIcons.failed,
              'Cần thêm ${minPhotos - valid} ảnh đạt (tối thiểu $minPhotos)',
            ),
          for (final text in fieldsTodo) _Line(AppIcons.failed, text),
          if (editable && clean)
            const _Line(
              AppIcons.done,
              'Đủ ảnh và thông tin. Bấm Gửi duyệt bên dưới.',
              tone: AppTone.success,
            ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text, {this.tone = AppTone.danger});

  final IconData icon;
  final String text;
  final AppTone tone;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.s2,
    children: [
      Icon(icon, size: AppSize.icon, color: toneColor(context, tone)),
      Expanded(child: AppText(text)),
    ],
  );
}
