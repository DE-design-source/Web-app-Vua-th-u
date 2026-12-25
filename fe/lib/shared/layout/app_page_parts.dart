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

/// Chữ "Map" của tên app "Vua Thầu Map" tô vàng như logo.
const String _mapSuffix = ' Map';

class _Title extends StatelessWidget {
  const _Title({
    required this.title,
    required this.subtitle,
    required this.showLogo,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final bool showLogo;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title.endsWith(_mapSuffix))
          Text.rich(
            TextSpan(
              text: title.substring(0, title.length - _mapSuffix.length),
              children: [
                TextSpan(
                  text: _mapSuffix,
                  style: TextStyle(color: AppColors.of(context).accent),
                ),
              ],
            ),
            maxLines: 1,
            style: TextStyle(
              fontSize: AppFont.lg,
              fontWeight: AppFont.bold,
              color: AppColors.of(context).onBrand,
            ),
          )
        else
          AppText(
            title,
            size: AppTextSize.large,
            tone: AppTone.onBrand,
            bold: true,
            maxLines: 1,
          ),
        if (sub != null)
          AppText(
            sub,
            size: AppTextSize.small,
            tone: AppTone.onBrandMuted,
            maxLines: 1,
          ),
      ],
    );
    if (leading case final lead?) {
      return Row(
        spacing: AppSpace.s3,
        children: [
          lead,
          Flexible(child: text),
        ],
      );
    }
    if (!showLogo) return text;
    return Row(
      spacing: AppSpace.s3,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Image.asset(
            'assets/images/app_icon.png',
            width: AppSize.iconLg,
            height: AppSize.iconLg,
            semanticLabel: 'Vua Thầu Map',
          ),
        ),
        Flexible(child: text),
      ],
    );
  }
}
