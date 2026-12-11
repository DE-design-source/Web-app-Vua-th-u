import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Hộp báo có tiêu đề đậm và câu giải thích, nền nhạt theo [tone]
/// (vd "Admin trả lại, bạn cần sửa" + ghi chú của admin).
class AppNote extends StatelessWidget {
  const AppNote({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    this.tone = AppStatusTone.wait,
  });

  final String title;
  final String message;
  final IconData icon;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = tone.colors(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s3),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s3,
          children: [
            Icon(icon, size: AppSize.icon, color: foreground),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s1,
                children: [
                  AppText(title, strong: true),
                  if (message.isNotEmpty)
                    AppText(message, size: AppTextSize.small),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
