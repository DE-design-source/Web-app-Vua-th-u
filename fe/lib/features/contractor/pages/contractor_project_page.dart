import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_project_controller.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/log_item.dart';
import 'package:buildmap/features/contractor/widgets/log_viewer.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/features/contractor/widgets/project_detail_bar.dart';
import 'package:buildmap/features/contractor/widgets/project_detail_body.dart';
import 'package:buildmap/features/contractor/widgets/project_icons.dart';
import 'package:buildmap/features/contractor/widgets/project_menu.dart';
import 'package:buildmap/shared/layout/app_cover_page.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:material_ui/material_ui.dart';

/// Chi tiết dự án nhà thầu: tiến độ, ảnh, nhật ký; chụp nhật ký, gửi báo cáo, sửa, xoá.
class ContractorProjectPage extends StatefulWidget {
  const ContractorProjectPage({
    super.key,
    required this.repo,
    required this.id,
  });

  final ContractorRepository repo;
  final int id;

  @override
  State<ContractorProjectPage> createState() => _ContractorProjectPageState();
}

class _ContractorProjectPageState extends State<ContractorProjectPage> {
  late final ContractorProjectController _controller =
      ContractorProjectController(widget.repo, widget.id);
  String _shownLoadError = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onLoadError);
    unawaited(_controller.load());
  }

  /// Đã có chi tiết mà tải lại lỗi (kéo tải lại, sau khi xoá nhật ký...): báo, giữ nội dung cũ.
  void _onLoadError() {
    final error = _controller.loadError;
    if (error == _shownLoadError) return;
    _shownLoadError = error;
    if (error.isNotEmpty && _controller.detail != null && mounted) {
      showAppSnackBar(context, error);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toast(String? message) {
    final text = message ?? _controller.error;
    if (text.isNotEmpty && mounted) showAppSnackBar(context, text);
  }

  Future<void> _push(String route, {Object? arguments}) async {
    await Navigator.pushNamed(context, route, arguments: arguments);
    if (mounted) await _controller.load();
  }

  Future<void> _onCapture() => _push(AppRoutes.ntCaptureFor(widget.id));

  Future<void> _onReport(NtLog log) =>
      Navigator.pushNamed(context, AppRoutes.ntReport(widget.id, log.id));

  /// "Chia sẻ": gửi báo cáo nhật ký mới nhất cho chủ nhà.
  Future<void> _onShare() async {
    final latest = _controller.latest;
    if (latest == null) {
      showAppSnackBar(
        context,
        'Chưa có nhật ký. Chụp nhật ký hôm nay rồi gửi báo cáo cho khách.',
      );
      return;
    }
    await _onReport(latest);
  }

  Future<void> _onMore() async {
    final project = _controller.detail?.project;
    if (project == null) return;
    final action = await showProjectMenu(context, done: project.isDone);
    if (!mounted || action == null) return;
    switch (action) {
      case ProjectAction.edit:
        await _push(AppRoutes.ntProjectEdit(widget.id), arguments: project);
      case ProjectAction.status:
        await _onToggleStatus(project);
      case ProjectAction.delete:
        await _onDelete(project);
    }
  }

  Future<void> _onToggleStatus(NtProject project) async {
    if (!project.isDone) {
      final ok = await showAppConfirmDialog(
        context,
        title: 'Đánh dấu hoàn thành?',
        message: 'Dự án chuyển sang Hoàn thành, tiến độ 100%.',
        confirmLabel: 'Hoàn thành',
        danger: false,
      );
      if (!ok) return;
    }
    _toast(await _controller.toggleStatus());
  }

  Future<void> _onDelete(NtProject project) async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'Xoá dự án ${project.name}?',
      message: 'Dự án và nhật ký sẽ không còn trong hồ sơ năng lực.',
      confirmLabel: 'Xoá',
    );
    if (!ok) return;
    final message = await _controller.deleteProject();
    _toast(message);
    if (message != null && mounted) Navigator.pop(context, true);
  }

  Future<void> _onLogMenu(NtLog log) async {
    final action = await showLogMenu(context);
    if (!mounted || action == null) return;
    switch (action) {
      case LogAction.report:
        await _onReport(log);
      case LogAction.delete:
        final ok = await showAppConfirmDialog(
          context,
          title: 'Xoá nhật ký này?',
          message: log.note.isNotEmpty
              ? log.note
              : 'Nhật ký ${logDay(log.takenAt)} và ảnh sẽ bị xoá.',
          confirmLabel: 'Xoá',
        );
        if (ok) _toast(await _controller.deleteLog(log.id));
    }
  }

  Future<void> _onPlay(NtMedia video) async {
    final opened = await openExternalUrl(_controller.videoUri(video.src));
    if (!opened && mounted) showAppSnackBar(context, 'Không mở được video.');
  }

  void _onOpen(List<NtMedia> media, int start, NtLog? log) {
    final name = _controller.detail?.project.name ?? '';
    final takenAt = log?.takenAt;
    unawaited(
      showLogViewer(
        context,
        photos: [for (final m in media) _controller.photo(m.id, small: false)],
        thumbs: [for (final m in media) _controller.photo(m.id)],
        start: start,
        subtitle: [
          name,
          if (takenAt != null) logDay(takenAt),
        ].where((x) => x.isNotEmpty).join(' · '),
        info: switch (log) {
          final l? => LogViewerInfo(
            gps: l.hasGps,
            when: ntReviewClock(l.takenAt),
            place: l.address,
          ),
          null => null,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final detail = _controller.detail;
      if (detail == null) {
        return AppPage(
          title: 'Dự án',
          body: _controller.loading
              ? const AppLoading()
              : AppEmptyState.error(
                  _controller.loadError,
                  onRetry: _controller.load,
                ),
        );
      }
      final project = detail.project;
      return AppCoverPage(
        title: project.name,
        subtitle: project.address.isEmpty ? null : project.address,
        cover: AppPhoto(
          source: _controller.cover(project),
          label: 'Ảnh bìa ${project.name}',
        ),
        badge: AppPill(
          statusLabel(project.status),
          tone: project.isDone ? AppStatusTone.ok : AppStatusTone.done,
          solid: true,
        ),
        actions: [
          AppCoverButton(
            icon: ProjectIcons.share,
            label: 'Chia sẻ dự án ${project.name}',
            onPressed: _onShare,
          ),
          AppCoverButton(
            icon: ProjectIcons.more,
            label: 'Thêm tùy chọn dự án ${project.name}',
            onPressed: _controller.busy ? null : _onMore,
          ),
        ],
        bottom: ProjectDetailBar(
          done: project.isDone,
          onShare: _onShare,
          onCapture: _onCapture,
        ),
        body: _controller.loading
            ? const AppLoading()
            : RefreshIndicator(
                onRefresh: _controller.load,
                color: AppColors.of(context).primary,
                child: ProjectDetailBody(
                  controller: _controller,
                  detail: detail,
                  onOpen: _onOpen,
                  onPlay: _onPlay,
                  onLogMenu: _onLogMenu,
                ),
              ),
      );
    },
  );
}
