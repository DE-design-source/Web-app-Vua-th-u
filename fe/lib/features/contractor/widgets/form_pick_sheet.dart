import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Lọc không dấu; khớp trọn từ xếp trước: "an khanh" ra "Phường An Khánh" trước "Phường Tân Khánh".
List<String> filterPlaces(List<String> items, String query) {
  final k = fold(query.trim());
  if (k.isEmpty) return items;
  int rank(String item) {
    final f = fold(item);
    if (f == k || f.endsWith(' $k')) return 0;
    return f.contains(' $k') || f.startsWith(k) ? 1 : 2;
  }

  final found = [
    for (final item in items)
      if (fold(item).contains(k)) item,
  ];
  return found..sort((a, b) => rank(a).compareTo(rank(b)));
}

/// Bảng chọn có ô tìm (tỉnh / phường). Trả mục đã chọn, null nếu đóng.
Future<String?> showFormPickSheet(
  BuildContext context, {
  required String title,
  required List<String> items,
  required String hint,
}) => showAppBottomSheet<String>(
  context,
  builder: (_) => FormPickSheet(title: title, items: items, hint: hint),
);

class FormPickSheet extends StatefulWidget {
  const FormPickSheet({
    super.key,
    required this.title,
    required this.items,
    required this.hint,
  });

  final String title;
  final List<String> items;
  final String hint;

  @override
  State<FormPickSheet> createState() => _FormPickSheetState();
}

class _FormPickSheetState extends State<FormPickSheet> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = filterPlaces(widget.items, _query.text);
    final height = MediaQuery.sizeOf(context).height * 0.55;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        AppText(widget.title, size: AppTextSize.large, bold: true),
        AppTextField(
          label: 'Tìm',
          controller: _query,
          placeholder: widget.hint,
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(
          height: height,
          child: rows.isEmpty
              ? const AppEmptyState(title: 'Không có kết quả.')
              : ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) => AppListTile(
                    title: rows[i],
                    onTap: () => Navigator.pop(context, rows[i]),
                  ),
                ),
        ),
      ],
    );
  }
}
