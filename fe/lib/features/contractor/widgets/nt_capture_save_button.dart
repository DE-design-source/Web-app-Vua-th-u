import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/storage/photo_share.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bản web (iPhone): nút lưu ảnh vừa chụp vào máy qua bảng chia sẻ. App đã tự lưu nên không hiện.
class NtCaptureSaveButton extends StatelessWidget {
  const NtCaptureSaveButton({
    super.key,
    required this.photos,
    this.share = const DevicePhotoShare(),
  });

  final List<({String name, Uint8List bytes})> photos;
  final PhotoShare share;

  void _onSave(BuildContext context) {
    // Gọi ngay trong cú bấm: trình duyệt chỉ cho mở bảng chia sẻ lúc này.
    unawaited(
      share.share(photos).then((problem) {
        if (problem.isNotEmpty && context.mounted) {
          showAppError(context, problem);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!share.isSupported || photos.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        AppButton(
          label: 'Lưu ${photos.length} ảnh vào máy',
          icon: AppIcons.download,
          variant: AppButtonVariant.secondary,
          onPressed: () => _onSave(context),
        ),
        const AppText(
          'Chọn "Lưu hình ảnh" để ảnh vào thư viện Ảnh.',
          size: AppTextSize.caption,
          tone: AppTone.muted,
        ),
      ],
    );
  }
}
