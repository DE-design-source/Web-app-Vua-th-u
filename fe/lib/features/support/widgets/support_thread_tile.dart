import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/support_topics.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Một dòng câu hỏi: tiêu đề, giờ, tin cuối, tình trạng, số tin chưa xem.
class SupportThreadTile extends StatelessWidget {
  const SupportThreadTile({
    super.key,
    required this.thread,
    required this.contractor,
    required this.now,
    required this.onTap,
  });

  final SupportThread thread;
  final bool contractor;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = supportStatusText(thread, contractor: contractor);
    final at = thread.lastAt;
    return AppCard(
      onTap: onTap,
      child: Row(
        spacing: AppSpace.s3,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s1,
              children: [
                AppText(thread.title, strong: true, maxLines: 1),
                if (thread.lastText.isNotEmpty)
                  AppText(
                    supportLastText(thread),
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                    maxLines: 2,
                  ),
                if (status.isNotEmpty)
                  AppText(
                    status,
                    size: AppTextSize.caption,
                    strong: true,
                    tone: thread.isOpen ? AppTone.warning : AppTone.success,
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: AppSpace.s2,
            children: [
              if (at != null)
                AppText(
                  supportTime(at, now),
                  size: AppTextSize.caption,
                  tone: AppTone.muted,
                ),
              if (thread.unread > 0)
                AppBadge('${thread.unread}', tone: AppStatusTone.bad),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cùng ngày thì giờ "14:05", khác ngày thì "20/12".
String supportTime(DateTime at, DateTime now) =>
    formatDate(at) == formatDate(now)
    ? formatClock(at)
    : formatDate(at).substring(0, 5);
