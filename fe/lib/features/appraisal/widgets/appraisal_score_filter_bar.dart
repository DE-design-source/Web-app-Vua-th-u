import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:material_ui/material_ui.dart';

/// Lọc Tất cả / Đã chấm / Chưa chấm trên danh sách thẩm định (25/12/2026).
class AppraisalScoreFilterBar extends StatelessWidget {
  const AppraisalScoreFilterBar({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final AppraisalScoreFilter selected;
  final ValueChanged<AppraisalScoreFilter> onSelect;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.s4,
      AppSpace.s4,
      AppSpace.s4,
      0,
    ),
    child: Wrap(
      spacing: AppSpace.s2,
      runSpacing: AppSpace.s2,
      children: [
        for (final f in AppraisalScoreFilter.values)
          AppFilterChip(
            label: f.label,
            selected: f == selected,
            onTap: () => onSelect(f),
          ),
      ],
    ),
  );
}
