part of 'app_page.dart';

/// Vạch kéo, tiêu đề lớn và nút đóng tròn của dạng bảng trượt.
class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, required this.colors});

  final String title;
  final AppColors colors;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.s4,
      AppSpace.s2,
      AppSpace.s3,
      0,
    ),
    child: Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.full),
          child: SizedBox(
            width: AppSize.iconLg,
            height: AppSpace.s1,
            child: ColoredBox(color: colors.borderStrong),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: AppText(title, size: AppTextSize.title, bold: true),
            ),
            ActionIconTheme(
              data: ActionIconThemeData(
                backButtonIconBuilder: (_) => const Icon(AppIcons.close),
              ),
              child: Material(
                color: colors.surfaceAlt,
                shape: const CircleBorder(),
                child: BackButton(color: colors.text),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Gradient extends StatelessWidget {
  const _Gradient({required this.colors});

  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.brandStrong, colors.brand, colors.brandSoft],
        ),
      ),
    );
  }
}

/// Thanh đầu trang nền trong suốt vẽ trên dải chuyển màu.
class _GradientBar extends StatelessWidget implements PreferredSizeWidget {
  const _GradientBar({required this.colors, required this.bar});

  final AppColors colors;
  final AppBar bar;

  @override
  Size get preferredSize => bar.preferredSize;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: _Gradient(colors: colors)),
      bar,
    ],
  );
}
