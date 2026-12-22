import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Câu mẫu bấm nhanh cho ghi chú thẩm định (slide 31): nhóm "Điểm tốt" và "Cần lưu ý", danh sách do admin
/// sửa ở Cấu hình web. Nhóm rỗng thì ẩn.
class AppraisalTips extends StatelessWidget {
  const AppraisalTips({
    super.key,
    required this.good,
    required this.care,
    required this.onPick,
  });

  final List<String> good;
  final List<String> care;

  /// null: đang lưu, khoá các chip.
  final ValueChanged<String>? onPick;

  @override
  Widget build(BuildContext context) {
    final pick = onPick;
    Widget group(String title, AppTone tone, List<String> tips) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s2,
      children: [
        AppText(title, size: AppTextSize.small, tone: tone, strong: true),
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s2,
          children: [
            for (final t in tips)
              AppFilterChip(
                label: t,
                selected: false,
                onTap: pick == null ? () {} : () => pick(t),
              ),
          ],
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        if (good.isNotEmpty) group('Điểm tốt', AppTone.success, good),
        if (care.isNotEmpty) group('Cần lưu ý', AppTone.danger, care),
      ],
    );
  }
}

/// Thêm câu mẫu [tip] vào cuối ghi chú [note], nối bằng " · " (như web), cắt ở [max] ký tự.
String appendTip(String note, String tip, int max) {
  final head = note.trimRight();
  final next = head.isEmpty ? tip : '$head · $tip';
  return next.length > max ? next.substring(0, max) : next;
}
