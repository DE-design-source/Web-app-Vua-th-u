import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Nút xem video của nhật ký (mở bằng ứng dụng ngoài, link đã có chữ ký).
class LogVideos extends StatelessWidget {
  const LogVideos({super.key, required this.videos, required this.onPlay});

  final List<NtMedia> videos;
  final ValueChanged<NtMedia> onPlay;

  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AppSpace.s2,
      children: [
        for (final (i, v) in videos.indexed)
          AppButton(
            label: videos.length > 1 ? 'Video ${i + 1}' : 'Xem video',
            icon: AppIcons.play,
            variant: AppButtonVariant.ghost,
            expand: false,
            onPressed: () => onPlay(v),
          ),
      ],
    );
  }
}
