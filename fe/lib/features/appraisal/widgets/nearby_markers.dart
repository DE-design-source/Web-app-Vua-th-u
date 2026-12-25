import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Chấm xanh vị trí đang đứng, có vòng loang nhẹ (tắt khi máy bật giảm chuyển động).
class NearbyUserDot extends StatefulWidget {
  const NearbyUserDot({super.key});

  /// Cỡ ô chứa cả vòng loang.
  static const double size = AppSize.iconLg;

  @override
  State<NearbyUserDot> createState() => _NearbyUserDotState();
}

class _NearbyUserDotState extends State<NearbyUserDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: AppMotion.fast * 12,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      label: 'Vị trí của tôi',
      image: true,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: NearbyUserDot.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => Opacity(
                opacity: 1 - _pulse.value,
                child: Transform.scale(
                  scale: 0.4 + 0.6 * _pulse.value,
                  child: Material(
                    color: c.pinMine.withValues(alpha: 0.3),
                    shape: const CircleBorder(),
                    child: const SizedBox.square(dimension: NearbyUserDot.size),
                  ),
                ),
              ),
            ),
            Material(
              color: c.pinMine,
              elevation: 2,
              shape: CircleBorder(side: BorderSide(color: c.surface, width: 3)),
              child: const SizedBox.square(dimension: AppSpace.s4),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ghim tròn đánh số theo thứ tự danh sách: xanh đậm, đang chọn thì vàng.
class NearbyPin extends StatelessWidget {
  const NearbyPin({
    super.key,
    required this.number,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final int number;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Material(
            color: selected ? c.accent : c.brand,
            elevation: selected ? 6 : 3,
            shape: CircleBorder(side: BorderSide(color: c.surface, width: 2)),
            child: SizedBox.square(
              dimension: selected ? AppSize.grid + AppSpace.s1 : AppSize.grid,
              child: Center(
                child: AppText(
                  '$number',
                  size: AppTextSize.small,
                  bold: true,
                  tone: selected ? AppTone.onAccent : AppTone.onBrand,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nhãn trắng nhỏ ghi bán kính, đặt ở đỉnh vòng quét.
class NearbyRadiusLabel extends StatelessWidget {
  const NearbyRadiusLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Center(
      child: Material(
        color: c.surface,
        elevation: 2,
        shape: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s2,
            vertical: AppSpace.s1,
          ),
          child: AppText(
            text,
            size: AppTextSize.caption,
            strong: true,
            tone: AppTone.info,
          ),
        ),
      ),
    );
  }
}
