import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Chip viền bo tròn để mở nội dung, như "3. Thi công móng · 1 bộ";
/// chữ dài thì xuống dòng, vùng chạm tối thiểu 48.
class AppOutlineChip extends StatelessWidget {
  const AppOutlineChip({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      child: Material(
        color: c.surface,
        shape: StadiumBorder(side: BorderSide(color: c.borderStrong)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.control),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s4,
                vertical: AppSpace.s2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [Flexible(child: AppText(label, strong: true))],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
