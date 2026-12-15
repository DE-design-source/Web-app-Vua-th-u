import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_confirm.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_media.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_save_button.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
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

/// Màn "Xác nhận nhật ký": ảnh, video vừa chụp (ô "Chụp thêm"), công trình, hạng mục, ghi chú; Tải lên.
class NtCaptureReview extends StatelessWidget {
  const NtCaptureReview({
    super.key,
    required this.controller,
    required this.note,
    required this.noteAnchor,
    required this.onPick,
    required this.onBack,
    required this.onUpload,
  });

  final ContractorCaptureController controller;
  final TextEditingController note;
  final FocusNode noteAnchor;
  final VoidCallback? onPick;
  final VoidCallback onBack;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final position = controller.location?.position;
    final gps = position == null ? '' : ' · GPS ±${position.accuracy.round()}m';
    final media = controller.mediaLabel;
    final busy = controller.uploading || controller.loadingProjects;
    // Giờ của nhật ký là giờ chụp ảnh đầu tiên (chỉ có video thì lấy giờ hiện tại).
    final shots = controller.shots;
    final takenAt = shots.isEmpty ? DateTime.now() : shots.first.takenAt;
    return AppPage(
      title: 'Xác nhận nhật ký',
      subtitle: '${ntReviewClock(takenAt)}$gps',
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          NtCaptureMedia(controller: controller, onMore: busy ? null : onBack),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s4),
            child: NtCaptureSaveButton(
              photos: [for (final s in shots) (name: s.name, bytes: s.bytes)],
            ),
          ),
          NtCaptureConfirm(
            controller: controller,
            note: note,
            noteAnchor: noteAnchor,
            onPick: onPick,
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
          if (controller.loadingProjects)
            const AppText('Đang tải danh sách dự án…', tone: AppTone.muted),
          if (controller.error.isNotEmpty)
            AppAlert(controller.error, tone: AppStatusTone.bad),
          AppButton(
            label: media.isEmpty ? 'Tải lên' : 'Tải lên $media',
            icon: AppIcons.upload,
            loading: busy,
            onPressed: controller.hasMedia ? onUpload : null,
          ),
        ],
      ),
    );
  }
}
