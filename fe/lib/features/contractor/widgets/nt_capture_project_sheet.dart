import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Lựa chọn ở bảng "Nhật ký này của dự án nào?".
sealed class NtProjectChoice {
  const NtProjectChoice();
}

final class NtPickedProject extends NtProjectChoice {
  const NtPickedProject(this.project);

  final NtProject project;
}

final class NtNewProject extends NtProjectChoice {
  const NtNewProject();
}

/// Dự án đang thi công trước, mục "ĐÃ HOÀN THÀNH", cuối cùng là "Tạo dự án mới".
Future<NtProjectChoice?> showNtProjectPicker(
  BuildContext context, {
  required ContractorRepository repository,
  required List<NtProject> projects,
}) => showAppBottomSheet<NtProjectChoice>(
  context,
  builder: (context) =>
      NtCaptureProjectSheet(repository: repository, projects: projects),
);

/// Chọn dự án cho nhật ký; "Tạo dự án mới" mở form rồi lấy dự án vừa tạo. null khi bỏ.
Future<NtProject?> pickNtCaptureProject(
  BuildContext context, {
  required ContractorRepository repository,
  required List<NtProject> projects,
}) async {
  final choice = await showNtProjectPicker(
    context,
    repository: repository,
    projects: projects,
  );
  if (!context.mounted) return null;
  switch (choice) {
    case NtPickedProject(:final project):
      return project;
    case NtNewProject():
      final created = await Navigator.pushNamed<Object?>(
        context,
        AppRoutes.ntProjectNew,
      );
      return created is NtProject ? created : null;
    case null:
      return null;
  }
}

class NtCaptureProjectSheet extends StatelessWidget {
  const NtCaptureProjectSheet({
    super.key,
    required this.repository,
    required this.projects,
  });

  final ContractorRepository repository;
  final List<NtProject> projects;

  @override
  Widget build(BuildContext context) {
    final active = [
      for (final p in projects)
        if (!p.isDone) p,
    ];
    final done = [
      for (final p in projects)
        if (p.isDone) p,
    ];
    final now = DateTime.now();
    Widget tile(NtProject p) => _ProjectRow(
      title: p.name,
      subtitle: '${statusLabel(p.status)} · Ngày ${daysOf(p, now)}',
      leading: _Cover(source: repository.coverSource(p.cover, p.coverUrl)),
      onTap: () => Navigator.pop(context, NtPickedProject(p)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: AppSpace.s2),
          child: AppText(
            'Nhật ký này của dự án nào?',
            size: AppTextSize.large,
            bold: true,
          ),
        ),
        for (final p in active) tile(p),
        if (done.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: AppSpace.s3, bottom: AppSpace.s1),
            child: AppText(
              'ĐÃ HOÀN THÀNH',
              size: AppTextSize.caption,
              tone: AppTone.muted,
              bold: true,
            ),
          ),
        for (final p in done) tile(p),
        _ProjectRow(
          title: 'Tạo dự án mới',
          leading: const AppIconBox(AppIcons.add, highlighted: true),
          onTap: () => Navigator.pop(context, const NtNewProject()),
        ),
      ],
    );
  }
}

class _ProjectRow extends StatelessWidget {
  const _ProjectRow({
    required this.title,
    required this.leading,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.header),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
          child: Row(
            spacing: AppSpace.s3,
            children: [
              leading,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(title, strong: true, maxLines: 1),
                    if (sub != null)
                      AppText(
                        sub,
                        size: AppTextSize.small,
                        tone: AppTone.muted,
                        maxLines: 1,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.source});

  final AppPhotoSource? source;

  @override
  Widget build(BuildContext context) {
    final s = source;
    return SizedBox.square(
      dimension: AppSize.iconLg,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: s == null
            ? const AppIconBox(AppIcons.stage)
            : AppPhoto(source: s, label: 'Ảnh bìa'),
      ),
    );
  }
}
