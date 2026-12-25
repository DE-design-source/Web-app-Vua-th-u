import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tấm trắng bo góc trên, nằm đè mép dưới bản đồ.
class NearbySheetFrame extends StatelessWidget {
  const NearbySheetFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.surface,
      elevation: 8,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            AppSpace.s5,
            AppSpace.s4,
            AppSpace.s4,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Chưa định vị: mời bấm nút định vị.
class NearbyStartCard extends StatelessWidget {
  const NearbyStartCard({
    super.key,
    required this.locating,
    required this.onLocate,
  });

  final bool locating;
  final VoidCallback onLocate;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s3,
    children: [
      const AppText(
        'Tìm công trình quanh bạn',
        size: AppTextSize.large,
        bold: true,
      ),
      const AppText(
        'Bấm nút định vị để lấy vị trí đang đứng, rồi quét công trình '
        'trong bán kính bạn chọn.',
        size: AppTextSize.small,
        tone: AppTone.muted,
      ),
      const SizedBox(height: AppSpace.s1),
      AppButton(
        label: 'Định vị vị trí của tôi',
        icon: AppIcons.myLocation,
        loading: locating,
        onPressed: onLocate,
      ),
    ],
  );
}

/// Định vị tắt hoặc bị từ chối: mở Cài đặt, hoặc để sau.
class NearbyDeniedCard extends StatelessWidget {
  const NearbyDeniedCard({
    super.key,
    required this.onSettings,
    required this.onLater,
  });

  final VoidCallback onSettings;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s3,
    children: [
      const Row(
        spacing: AppSpace.s3,
        children: [
          AppIconBox(AppIcons.warning, warm: true),
          Expanded(
            child: AppText(
              'Chưa bật định vị',
              size: AppTextSize.large,
              bold: true,
            ),
          ),
        ],
      ),
      const AppText(
        'App cần vị trí để tìm công trình gần bạn. Bật lại trong Cài đặt.',
        size: AppTextSize.small,
        tone: AppTone.muted,
      ),
      const SizedBox(height: AppSpace.s1),
      Row(
        spacing: AppSpace.s3,
        children: [
          Expanded(
            child: AppButton(
              label: 'Để sau',
              variant: AppButtonVariant.secondary,
              onPressed: onLater,
            ),
          ),
          Expanded(
            child: AppButton(label: 'Mở Cài đặt', onPressed: onSettings),
          ),
        ],
      ),
    ],
  );
}
