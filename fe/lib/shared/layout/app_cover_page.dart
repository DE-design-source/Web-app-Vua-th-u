import 'dart:math' as math;

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Khung trang chi tiết có ảnh bìa tràn viền: nút nổi trên ảnh, nhãn, tiêu đề, địa chỉ.
class AppCoverPage extends StatelessWidget {
  const AppCoverPage({
    super.key,
    required this.title,
    required this.cover,
    required this.body,
    this.subtitle,
    this.badge,
    this.actions = const [],
    this.bottom,
  });

  final String title;
  final String? subtitle;

  /// Ảnh bìa, phủ kín đầu trang.
  final Widget cover;

  /// Nhãn trên tiêu đề, ví dụ tình trạng.
  final Widget? badge;

  /// Nút góc phải, dùng [AppCoverButton].
  final List<Widget> actions;
  final Widget body;

  /// Thanh nút cố định dưới trang.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final height = math.min(size.width * 10 / 16, size.height * 0.4) + top;
    final back = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    final sub = subtitle;
    final tag = badge;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: c.surfaceAlt, child: cover),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0, 0.35, 0.55, 1],
                        colors: [
                          c.brandStrong.withValues(alpha: 0.55),
                          c.brandStrong.withValues(alpha: 0),
                          c.brandStrong.withValues(alpha: 0),
                          c.brandStrong.withValues(alpha: 0.85),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: top + AppSpace.s3,
                    left: AppSpace.s3,
                    right: AppSpace.s3,
                    child: Row(
                      spacing: AppSpace.s2,
                      children: [
                        if (back)
                          AppCoverButton(
                            icon: AppIcons.back,
                            label: 'Quay lại',
                            onPressed: () => Navigator.maybePop(context),
                          ),
                        const Spacer(),
                        ...actions,
                      ],
                    ),
                  ),
                  Positioned(
                    left: AppSpace.s4,
                    right: AppSpace.s4,
                    bottom: AppSpace.s3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpace.s1,
                      children: [
                        ?tag,
                        AppText(
                          title,
                          size: AppTextSize.display,
                          tone: AppTone.onBrand,
                          bold: true,
                          maxLines: 2,
                        ),
                        if (sub != null)
                          Row(
                            spacing: AppSpace.s1,
                            children: [
                              Icon(
                                AppIcons.location,
                                size: AppFont.md,
                                color: c.accent,
                              ),
                              Expanded(
                                child: AppText(
                                  sub,
                                  size: AppTextSize.small,
                                  tone: AppTone.onBrandMuted,
                                  maxLines: 1,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
        bottomNavigationBar: bottom == null
            ? null
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s3),
                    child: bottom,
                  ),
                ),
              ),
      ),
    );
  }
}

/// Nút tròn nền xanh đậm trong mờ đặt trên ảnh bìa.
class AppCoverButton extends StatelessWidget {
  const AppCoverButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;

  /// Nói rõ đối tượng, ví dụ "Chia sẻ dự án A".
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.brandStrong.withValues(alpha: 0.5),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        onPressed: onPressed,
        tooltip: label,
        color: c.onBrand,
        icon: Icon(icon, size: AppSize.icon),
      ),
    );
  }
}
