part of 'app_list.dart';

class AppStat {
  const AppStat(this.label, this.value);

  final String label;
  final String value;
}

/// Dải số liệu trên nền xanh đậm.
class AppStatBar extends StatelessWidget {
  const AppStatBar(this.stats, {super.key});

  final List<AppStat> stats;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [c.brandSoft, c.brand, c.brandStrong],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s2,
        children: [
          for (final (index, stat) in stats.indexed)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    stat.label,
                    size: AppTextSize.caption,
                    tone: AppTone.onBrandMuted,
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: AppText(
                      stat.value,
                      size: AppTextSize.large,
                      bold: true,
                      tone: index == 0 ? AppTone.accent : AppTone.onBrand,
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
