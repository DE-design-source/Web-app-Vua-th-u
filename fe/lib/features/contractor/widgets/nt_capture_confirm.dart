import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Phần xác nhận nhật ký: CÔNG TRÌNH (khớp GPS), HẠNG MỤC HÔM NAY, GHI CHÚ.
class NtCaptureConfirm extends StatelessWidget {
  const NtCaptureConfirm({
    super.key,
    required this.controller,
    required this.note,
    required this.noteAnchor,
    required this.onPick,
  });

  final ContractorCaptureController controller;
  final TextEditingController note;

  /// Đặt ngay trước ô ghi chú; "Khác" chuyển tiêu điểm từ đây vào ô.
  final FocusNode noteAnchor;

  /// null: dự án đã chọn sẵn, không đổi được.
  final VoidCallback? onPick;

  void _onOther() {
    noteAnchor.requestFocus();
    noteAnchor.nextFocus();
  }

  @override
  Widget build(BuildContext context) {
    // Ảnh đã lưu, còn video: gửi tiếp vào đúng nhật ký đó, đổi dự án hay ghi chú lúc này sẽ không được nhận.
    final idle = !controller.uploading && !controller.started;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const NtCaption('CÔNG TRÌNH'),
        _ProjectCard(controller: controller, onPick: idle ? onPick : null),
        const NtCaption('HẠNG MỤC HÔM NAY'),
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s2,
          children: [
            for (final c in ntCaptureCategories)
              AppFilterChip(
                label: c,
                selected: controller.categories.contains(c),
                onTap: () {
                  if (idle) controller.toggleCategory(c);
                },
              ),
            AppFilterChip(
              label: '+ Khác',
              selected: false,
              onTap: () {
                if (idle) _onOther();
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Focus(
          focusNode: noteAnchor,
          skipTraversal: true,
          child: AppTextField(
            label: 'Ghi chú (không bắt buộc)',
            controller: note,
            placeholder: 'VD: Lắp cốp pha cột tầng 2, đủ 12 cột',
            maxLines: 3,
            maxLength: 300,
            enabled: idle,
          ),
        ),
      ],
    );
  }
}

/// Tiêu đề mục nhỏ viết hoa, như "CÔNG TRÌNH".
class NtCaption extends StatelessWidget {
  const NtCaption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s5, bottom: AppSpace.s2),
    child: AppText(
      text,
      size: AppTextSize.caption,
      tone: AppTone.muted,
      bold: true,
    ),
  );
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.controller, required this.onPick});

  final ContractorCaptureController controller;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final missing = controller.projectId == null && !controller.hasSite;
    final name = controller.targetName;
    final d = controller.distance;
    final near = d != null && d <= 200;
    return AppCard(
      selected: missing,
      onTap: onPick,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s1,
        children: [
          Row(
            spacing: AppSpace.s2,
            children: [
              Expanded(
                child: AppText(
                  missing
                      ? 'Chọn dự án cho nhật ký'
                      : name.isNotEmpty
                      ? name
                      : 'Dự án',
                  size: AppTextSize.large,
                  bold: true,
                ),
              ),
              if (onPick != null)
                AppText(
                  missing ? 'Chọn' : 'Đổi',
                  tone: AppTone.link,
                  strong: true,
                ),
            ],
          ),
          if (d != null)
            Row(
              spacing: AppSpace.s2,
              children: [
                Icon(
                  near ? AppIcons.check : AppIcons.location,
                  size: AppSize.icon,
                  color: toneColor(
                    context,
                    near ? AppTone.success : AppTone.danger,
                  ),
                ),
                Expanded(
                  child: AppText(
                    near
                        ? 'Khớp vị trí GPS · cách ${formatDistance(d)}'
                        : 'Cách công trình ${formatDistance(d)}, '
                              'kiểm tra lại đúng dự án chưa',
                    size: AppTextSize.small,
                    tone: near ? AppTone.success : AppTone.danger,
                    strong: true,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
