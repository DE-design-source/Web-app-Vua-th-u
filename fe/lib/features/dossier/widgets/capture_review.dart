import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_review_footer.dart';
import 'package:buildmap/features/dossier/widgets/capture_review_tile.dart';
import 'package:buildmap/features/dossier/widgets/dossier_videos.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Màn xác nhận sau khi bấm Xong: lưới ảnh đã chụp (kết quả AI từng ảnh), video, nút Tải lên.
class CaptureReview extends StatelessWidget {
  const CaptureReview({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onUpload,
  });

  final CaptureController controller;

  /// Về máy ảnh chụp tiếp.
  final VoidCallback onBack;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    final shots = controller.shots;
    final videos = controller.videos;
    final idle = !controller.uploading;
    final total = controller.have + shots.length;
    final min = controller.minPhotos;
    final media = [
      if (shots.isNotEmpty) '${shots.length} ảnh',
      if (videos.isNotEmpty) '${videos.length} video',
    ];
    return AppPage(
      title: videos.isEmpty
          ? '${shots.length} ảnh vừa chụp'
          : media.join(' · '),
      subtitle: total >= min
          ? 'Hồ sơ $total ảnh'
          : 'Cần ít nhất $min ảnh, còn thiếu ${min - total}',
      bottom: CaptureReviewFooter(
        controller: controller,
        uploadLabel: media.isEmpty ? 'Tải lên' : 'Tải lên ${media.join(' + ')}',
        onBack: onBack,
        onUpload: onUpload,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          AppSectionHeader('ẢNH ĐÃ CHỤP · ${shots.length}', small: true),
          const SizedBox(height: AppSpace.s2),
          GridView.count(
            crossAxisCount: 4,
            mainAxisSpacing: AppSpace.s2,
            crossAxisSpacing: AppSpace.s2,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final (k, shot) in shots.indexed)
                CaptureReviewTile(
                  shot: shot,
                  number: k + 1,
                  check: controller.checks?[shot.name],
                  onRemove: idle ? () => controller.removeAt(k) : null,
                  onRetake: idle
                      ? () {
                          controller.removeAt(k);
                          onBack();
                        }
                      : null,
                ),
              if (idle && !controller.full) _MoreTile(onTap: onBack),
            ],
          ),
          if (videos.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s4),
            AppSectionHeader(
              'VIDEO · ${videos.length}/${controller.maxVideos}',
              small: true,
            ),
            for (final (k, video) in videos.indexed)
              AppListTile(
                leading: AppIcons.video,
                title: 'Video ${k + 1} · ${videoSizeText(video.bytes.length)}',
                trailing: AppIconButton(
                  icon: AppIcons.delete,
                  label: 'Bỏ video ${k + 1}',
                  onPressed: idle ? () => controller.removeVideoAt(k) : null,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Ô "+ Chụp thêm": về máy ảnh.
class _MoreTile extends StatelessWidget {
  const _MoreTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: 'Chụp thêm',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Material(
          color: c.primaryTint,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpace.s1,
              children: [
                Icon(AppIcons.add, color: c.primary),
                const AppText(
                  'Chụp thêm',
                  size: AppTextSize.caption,
                  tone: AppTone.primary,
                  bold: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
