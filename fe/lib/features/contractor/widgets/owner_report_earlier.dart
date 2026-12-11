import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/widgets/log_item.dart';
import 'package:buildmap/features/contractor/widgets/owner_report_grid.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Mở ảnh thứ [index] của nhật ký [log].
typedef OwnerReportOpenLog = void Function(NtPublicLog log, int index);

/// "Nhật ký trước đây": ngày + ghi chú, dải 3 ảnh nhỏ.
class OwnerReportEarlier extends StatelessWidget {
  const OwnerReportEarlier({
    super.key,
    required this.logs,
    required this.smallUrl,
    required this.onOpen,
  });

  final List<NtPublicLog> logs;

  /// Đường dẫn ảnh tương đối -> link ảnh nhỏ.
  final String Function(String path) smallUrl;
  final OwnerReportOpenLog onOpen;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.s4,
      AppSpace.s4,
      AppSpace.s4,
      AppSpace.s1,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText('Nhật ký trước đây', size: AppTextSize.large, bold: true),
        for (final log in logs)
          _Log(log: log, smallUrl: smallUrl, onOpen: onOpen),
      ],
    ),
  );
}

class _Log extends StatelessWidget {
  const _Log({required this.log, required this.smallUrl, required this.onOpen});

  final NtPublicLog log;
  final String Function(String path) smallUrl;
  final OwnerReportOpenLog onOpen;

  @override
  Widget build(BuildContext context) {
    final photos = log.photos;
    final note = log.note.trim();
    return InkWell(
      onTap: photos.isEmpty ? null : () => onOpen(log, 0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            Row(
              spacing: AppSpace.s2,
              children: [
                AppText(logDay(log.takenAt), bold: true),
                Expanded(
                  child: AppText(
                    note.isNotEmpty ? note : 'Nhật ký thi công',
                    strong: true,
                    maxLines: 1,
                  ),
                ),
                if (photos.isNotEmpty)
                  Icon(AppIcons.next, color: AppColors.of(context).textSubtle),
              ],
            ),
            if (photos.isNotEmpty)
              SizedBox(
                height: AppSize.thumb,
                child: Row(
                  spacing: AppSpace.s2,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Expanded(
                        child: i < photos.length
                            ? OwnerReportTile(
                                url: smallUrl(photos[i]),
                                label:
                                    'Xem ảnh ${i + 1} ngày '
                                    '${logDay(log.takenAt)}',
                                onTap: () => onOpen(log, i),
                              )
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
