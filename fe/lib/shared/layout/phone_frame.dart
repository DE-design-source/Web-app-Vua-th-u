import 'package:flutter/foundation.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// App mở trên trình duyệt máy tính (góp ý 18/12/2026): giao diện app làm cho điện thoại, kéo giãn hết bề ngang
/// màn hình máy tính thì vỡ (ảnh to tràn màn, chữ cách xa). Màn rộng hơn [wideFrom] thì đặt app trong khung bề ngang
/// điện thoại ở giữa; điện thoại, máy tính bảng dọc và app cài trên máy giữ nguyên đầy màn hình.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child, this.web = kIsWeb});

  final Widget child;

  /// Chỉ áp dụng trên web (test truyền vào).
  final bool web;

  static const double width = 480;
  static const double wideFrom = 720;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (!web || media.size.width < wideFrom) return child;
    final c = AppColors.of(context);
    return ColoredBox(
      color: c.surfaceAlt,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            boxShadow: const [AppShadow.lg],
          ),
          child: SizedBox(
            width: width,
            height: media.size.height,
            child: ClipRect(
              child: MediaQuery(
                data: media.copyWith(size: Size(width, media.size.height)),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
