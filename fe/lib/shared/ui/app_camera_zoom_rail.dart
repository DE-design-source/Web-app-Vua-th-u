import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// ".5", "2", "10"; mức đang chọn thêm "x".
String appCameraZoomText(double level, {bool selected = false}) {
  final text = level < 1
      ? '.${(level * 10).round()}'
      : level == level.roundToDouble()
      ? '${level.round()}'
      : '$level';
  return selected ? '${text}x' : text;
}

/// Cột nút tròn chọn mức thu phóng, mức lớn ở trên; mức đang chọn viền vàng, chữ vàng.
class AppCameraZoomRail extends StatelessWidget {
  const AppCameraZoomRail({
    super.key,
    required this.levels,
    required this.selected,
    required this.onSelect,
  });

  final List<double> levels;
  final double selected;
  final ValueChanged<double>? onSelect;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final select = onSelect;
    // Mức đang dùng (vd 2.7 khi chụm ngón) hiện ở nút gần nhất phía dưới nó.
    final active = levels.lastWhere(
      (l) => l <= selected + 0.01,
      orElse: () => levels.first,
    );
    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final level in levels.reversed)
            Semantics(
              button: true,
              selected: level == active,
              label: 'Thu phóng ${appCameraZoomText(level, selected: true)}',
              excludeSemantics: true,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: select == null ? null : () => select(level),
                child: SizedBox.square(
                  dimension: AppSpace.s12,
                  child: Center(
                    child: Container(
                      width: AppSpace.s8 + AppSpace.s1,
                      height: AppSpace.s8 + AppSpace.s1,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.overlay,
                        shape: BoxShape.circle,
                        border: level == active
                            ? Border.all(
                                color: c.accent,
                                width: AppSpace.s1 / 2,
                              )
                            : null,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          level == active
                              ? appCameraZoomText(selected, selected: true)
                              : appCameraZoomText(level),
                          style: TextStyle(
                            fontFamily: AppFont.family,
                            fontSize: AppFont.xs,
                            fontWeight: AppFont.bold,
                            height: AppFont.lineTight,
                            color: level == active ? c.accent : c.onBrand,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
