import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/storage/photo_share.dart';
import 'package:buildmap/features/contractor/widgets/project_icons.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Nút "Chia sẻ": mở bảng chia sẻ của máy với ảnh vừa chụp (Zalo, Messenger, Lưu hình ảnh...).
/// Máy không chia sẻ được tệp thì không hiện.
class NtCaptureShareButton extends StatelessWidget {
  const NtCaptureShareButton({
    super.key,
    required this.photos,
    this.enabled = true,
    this.share = const SystemPhotoShare(),
  });

  final List<({String name, Uint8List bytes})> photos;
  final bool enabled;
  final PhotoShare share;

  void _onShare(BuildContext context) {
    // Gọi ngay trong cú bấm: trình duyệt chỉ cho mở bảng chia sẻ lúc này.
    unawaited(
      share.share(photos, origin: _origin(context)).then((problem) {
        if (problem.isNotEmpty && context.mounted) {
          showAppError(context, problem);
        }
      }),
    );
  }

  /// Vùng của nút trên màn hình: iPad neo bảng chia sẻ vào đây.
  Rect? _origin(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    if (!share.isSupported) return const SizedBox.shrink();
    return AppButton(
      label: 'Chia sẻ',
      icon: ProjectIcons.share,
      variant: AppButtonVariant.secondary,
      expand: false,
      onPressed: enabled && photos.isNotEmpty ? () => _onShare(context) : null,
    );
  }
}
