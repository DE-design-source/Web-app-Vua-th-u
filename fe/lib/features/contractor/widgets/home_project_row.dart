import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tông của nhãn "đã cập nhật hôm nay chưa".
AppStatusTone freshnessTone(NtFreshness value) => switch (value) {
  NtFreshDone() => AppStatusTone.draft,
  NtFreshNoLog() => AppStatusTone.warn,
  NtFreshToday() => AppStatusTone.ok,
  NtFreshStale(:final isYesterday) =>
    isYesterday ? AppStatusTone.ok : AppStatusTone.warn,
};

/// Ảnh bìa vuông nhỏ ở đầu dòng; không có ảnh thì ô trống.
class HomeThumb extends StatelessWidget {
  const HomeThumb({super.key, required this.source, required this.label});

  final AppPhotoSource? source;
  final String label;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSize.header + AppSpace.s2,
    child: AppPhotoTile(
      photo: AppPhoto(source: source, label: label),
    ),
  );
}

/// Một dự án ở Trang chủ: ảnh bìa, tên, trạng thái · ngày thứ mấy, nhãn cập nhật.
class HomeProjectRow extends StatelessWidget {
  const HomeProjectRow({
    super.key,
    required this.project,
    required this.cover,
    required this.now,
    required this.onTap,
  });

  final NtProject project;
  final AppPhotoSource? cover;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fresh = freshness(project, now);
    return AppCard(
      onTap: onTap,
      child: Row(
        spacing: AppSpace.s3,
        children: [
          HomeThumb(source: cover, label: 'Ảnh bìa ${project.name}'),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s1,
              children: [
                AppText(project.name, bold: true, maxLines: 2),
                AppText(
                  '${statusLabel(project.status)} · '
                  'Ngày ${daysOf(project, now)}',
                  size: AppTextSize.small,
                  tone: AppTone.muted,
                ),
                _Freshness(fresh),
              ],
            ),
          ),
          Icon(AppIcons.next, color: AppColors.of(context).textSubtle),
        ],
      ),
    );
  }
}

/// Chấm màu và chữ "Cập nhật hôm nay" / "Chưa cập nhật hôm nay" (thiết kế: chữ, không phải nhãn).
class _Freshness extends StatelessWidget {
  const _Freshness(this.value);

  final NtFreshness value;

  @override
  Widget build(BuildContext context) {
    final tone = switch (freshnessTone(value)) {
      AppStatusTone.ok => AppTone.success,
      AppStatusTone.warn || AppStatusTone.wait => AppTone.warning,
      AppStatusTone.bad => AppTone.danger,
      AppStatusTone.done => AppTone.info,
      AppStatusTone.draft => AppTone.muted,
    };
    return Row(
      spacing: AppSpace.s1,
      children: [
        ClipOval(
          child: ColoredBox(
            color: toneColor(context, tone),
            child: const SizedBox.square(dimension: AppSpace.s2),
          ),
        ),
        Flexible(
          child: AppText(
            value.label,
            size: AppTextSize.small,
            tone: tone,
            strong: true,
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}
