import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Phần xác nhận nhật ký: địa chỉ công trình (tự nhận theo chỗ chụp), hạng mục hôm nay, ghi chú.
class NtCaptureConfirm extends StatelessWidget {
  const NtCaptureConfirm({
    super.key,
    required this.controller,
    required this.note,
    required this.noteAnchor,
    this.onPick,
  });

  final ContractorCaptureController controller;
  final TextEditingController note;

  /// Đặt ngay trước ô ghi chú; "Khác" chuyển tiêu điểm từ đây vào ô.
  final FocusNode noteAnchor;

  /// "Chỉnh sửa" ở thẻ Dự án; null: dự án đã chọn sẵn hoặc đang tải lên.
  final VoidCallback? onPick;

  void _onOther() {
    noteAnchor.requestFocus();
    noteAnchor.nextFocus();
  }

  @override
  Widget build(BuildContext context) {
    final idle = !controller.uploading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProjectCard(controller: controller, onPick: idle ? onPick : null),
        const NtCaption('Chọn hạng mục hôm nay'),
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

  /// Như mẫu (góp ý 31/12/2026): nhãn "Dự án", địa chỉ tự lấy theo chỗ chụp, "Chỉnh sửa" mở danh sách dự án.
  @override
  Widget build(BuildContext context) {
    final address = controller.targetAddress;
    final name = controller.targetName;
    return AppCard(
      onTap: onPick,
      child: Row(
        spacing: AppSpace.s3,
        children: [
          Icon(
            AppIcons.location,
            size: AppSize.icon,
            color: toneColor(context, AppTone.normal),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s1,
              children: [
                const AppText(
                  'Dự án',
                  size: AppTextSize.caption,
                  tone: AppTone.muted,
                ),
                AppText(
                  address.isNotEmpty
                      ? address
                      : name.isNotEmpty
                      ? name
                      : 'Dự án',
                  bold: true,
                  maxLines: 2,
                ),
              ],
            ),
          ),
          if (onPick != null)
            const AppText('Chỉnh sửa', tone: AppTone.link, strong: true),
        ],
      ),
    );
  }
}
