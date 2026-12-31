import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_confirm.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_media.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_share_button.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/core/storage/photo_share.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Câu báo sau khi bấm Tải lên: lỗi lưu ảnh vào máy, tệp bị bỏ qua, nhật ký đã lưu.
/// [failed]: có phần hỏng (lỗi tải lên thì đã hiện ngay trên nút Tải lên).
({String text, bool failed}) ntUploadNotice(
  String saveError,
  NtUploadResult? result,
) {
  final skipped = result?.skipped ?? const <String>[];
  final text = [
    saveError,
    if (skipped.isNotEmpty) 'Bỏ qua: ${skipped.join('; ')}',
    if (result != null)
      result.message.isNotEmpty ? result.message : 'Đã lưu nhật ký.',
  ].where((s) => s.isNotEmpty).join('\n');
  return (
    text: text,
    failed: result == null || saveError.isNotEmpty || skipped.isNotEmpty,
  );
}

/// Màn xác nhận nhật ký: "Đã lưu n ảnh về máy", ảnh vừa chụp (ô "Chụp thêm"), địa chỉ, hạng mục,
/// ghi chú; Chia sẻ / Tải lên ngay / Bỏ qua.
class NtCaptureReview extends StatelessWidget {
  const NtCaptureReview({
    super.key,
    required this.controller,
    required this.note,
    required this.noteAnchor,
    required this.onPick,
    required this.onBack,
    required this.onUpload,
    required this.onSkip,
    this.share = const SystemPhotoShare(),
  });

  final ContractorCaptureController controller;
  final TextEditingController note;
  final FocusNode noteAnchor;

  /// null: dự án đã chọn sẵn, không đổi được.
  final VoidCallback? onPick;
  final VoidCallback onBack;
  final VoidCallback onUpload;

  /// Không tải lên: bỏ ảnh chờ, rời màn chụp (ảnh đã lưu vào máy vẫn còn).
  final VoidCallback onSkip;
  final PhotoShare share;

  @override
  Widget build(BuildContext context) {
    final position = controller.location?.position;
    final gps = position == null ? '' : ' · GPS ±${position.accuracy.round()}m';
    final busy = controller.uploading || controller.loadingProjects;
    // Giờ của nhật ký là giờ chụp ảnh đầu tiên (chưa có ảnh thì lấy giờ hiện tại).
    final shots = controller.shots;
    final takenAt = shots.isEmpty ? DateTime.now() : shots.first.takenAt;
    return AppPage(
      title: controller.allSaved
          ? 'Đã lưu ${shots.length} ảnh về máy'
          : 'Đã chụp ${shots.length} ảnh',
      subtitle: '${ntReviewClock(takenAt)}$gps',
      titleLeading: const AppIconBox(
        AppIcons.done,
        highlighted: true,
        round: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          const _UploadIntro(),
          const SizedBox(height: AppSpace.s4),
          AppCard(
            child: NtCaptureMedia(
              controller: controller,
              onMore: busy ? null : onBack,
            ),
          ),
          const SizedBox(height: AppSpace.s4),
          NtCaptureConfirm(
            controller: controller,
            note: note,
            noteAnchor: noteAnchor,
            onPick: busy ? null : onPick,
          ),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          if (controller.uploading)
            const AppText('Đang tải nhật ký…', tone: AppTone.muted),
          if (controller.error.isNotEmpty)
            AppAlert(controller.error, tone: AppStatusTone.bad),
          // "Chia sẻ", "Bỏ qua" rộng vừa chữ, "Tải lên ngay" lấp phần còn lại (không dư khoảng trắng);
          // màn quá hẹp / chữ quá to thì hai nút bên co lại, không tràn.
          LayoutBuilder(
            builder: (context, box) => Row(
              spacing: AppSpace.s2,
              children: [
                if (share.isSupported)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.36),
                    child: NtCaptureShareButton(
                      photos: [
                        for (final s in shots) (name: s.name, bytes: s.bytes),
                      ],
                      enabled: !busy,
                      share: share,
                    ),
                  ),
                Expanded(
                  child: AppButton(
                    label: 'Tải lên ngay',
                    variant: AppButtonVariant.brand,
                    loading: busy,
                    onPressed: controller.hasMedia ? onUpload : null,
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * 0.28),
                  child: AppButton(
                    label: 'Bỏ qua',
                    variant: AppButtonVariant.secondary,
                    expand: false,
                    onPressed: busy ? null : onSkip,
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

/// "Tải ảnh lên hồ sơ năng lực?" kèm lời mời.
class _UploadIntro extends StatelessWidget {
  const _UploadIntro();

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.s3,
    children: [
      Icon(
        AppIcons.upload,
        size: AppSize.iconLg,
        color: toneColor(context, AppTone.primary),
      ),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s1,
          children: [
            AppText(
              'Tải ảnh lên hồ sơ năng lực?',
              size: AppTextSize.large,
              bold: true,
            ),
            AppText(
              'Nâng tầm thương hiệu, kết nối khách hàng tiềm năng gần công '
              'trình đang thi công.',
              size: AppTextSize.small,
              tone: AppTone.muted,
            ),
          ],
        ),
      ),
    ],
  );
}
