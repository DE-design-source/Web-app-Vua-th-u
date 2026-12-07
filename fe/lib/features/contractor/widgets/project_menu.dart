import 'package:buildmap/features/contractor/widgets/project_icons.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

enum ProjectAction { edit, status, delete }

enum LogAction { report, delete }

/// Nút "..." của dự án: sửa, đổi tình trạng, xoá.
Future<ProjectAction?> showProjectMenu(
  BuildContext context, {
  required bool done,
}) => showAppBottomSheet<ProjectAction>(
  context,
  builder: (sheet) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppListTile(
        leading: ProjectIcons.edit,
        title: 'Sửa dự án, tiến độ',
        onTap: () => Navigator.pop(sheet, ProjectAction.edit),
      ),
      AppListTile(
        leading: done ? ProjectIcons.reopen : ProjectIcons.markDone,
        title: done ? 'Chuyển về Đang thi công' : 'Đánh dấu Hoàn thành',
        onTap: () => Navigator.pop(sheet, ProjectAction.status),
      ),
      AppListTile(
        leading: AppIcons.delete,
        title: 'Xoá dự án',
        tone: AppTone.danger,
        onTap: () => Navigator.pop(sheet, ProjectAction.delete),
      ),
    ],
  ),
);

/// Tùy chọn một nhật ký: gửi báo cáo cho khách hoặc xoá.
Future<LogAction?> showLogMenu(BuildContext context) =>
    showAppBottomSheet<LogAction>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppListTile(
            leading: ProjectIcons.report,
            title: 'Gửi báo cáo cho khách',
            tone: AppTone.primary,
            onTap: () => Navigator.pop(sheet, LogAction.report),
          ),
          AppListTile(
            leading: AppIcons.delete,
            title: 'Xoá nhật ký',
            tone: AppTone.danger,
            onTap: () => Navigator.pop(sheet, LogAction.delete),
          ),
        ],
      ),
    );
