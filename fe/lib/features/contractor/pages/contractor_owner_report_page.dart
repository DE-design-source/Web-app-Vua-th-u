import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_owner_report_controller.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/features/contractor/widgets/log_viewer.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/features/contractor/widgets/owner_report_earlier.dart';
import 'package:buildmap/features/contractor/widgets/owner_report_latest.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:material_ui/material_ui.dart';

/// "Báo cáo khách hàng" dựng trong app (app cũ: OwnerReportScreen), mở từ "Xem hồ sơ" ở Khám phá:
/// cập nhật mới nhất, lưới ảnh, tiến độ, nhật ký trước đây; cuối trang Gọi nhà thầu · Nhắn Zalo.
class ContractorOwnerReportPage extends StatefulWidget {
  const ContractorOwnerReportPage({
    super.key,
    required this.repo,
    required this.portfolio,
    required this.project,
    this.open = openExternalUrl,
  });

  final ContractorRepository repo;

  /// Hồ sơ năng lực `/nt/<mã>` của tin.
  final String portfolio;

  /// Tên dự án của tin.
  final String project;
  final NtUrlOpener open;

  @override
  State<ContractorOwnerReportPage> createState() =>
      _ContractorOwnerReportPageState();
}

class _ContractorOwnerReportPageState extends State<ContractorOwnerReportPage> {
  late final ContractorOwnerReportController _controller =
      ContractorOwnerReportController(
        widget.repo,
        portfolio: widget.portfolio,
        project: widget.project,
      );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _small(String path) => widget.repo.webUrl('$path?size=small');

  void _onView(List<String> paths, int start, DateTime takenAt) {
    final r = _controller.report;
    unawaited(
      showLogViewer(
        context,
        photos: [
          for (final p in paths)
            AppPhotoSource(widget.repo.webUrl(p), const {}),
        ],
        thumbs: [for (final p in paths) AppPhotoSource(_small(p), const {})],
        start: start,
        subtitle: [
          r?.project ?? '',
          ntReviewClock(takenAt),
        ].where((s) => s.isNotEmpty).join(' · '),
      ),
    );
  }

  Future<void> _onOpen(Uri uri, String failure) async {
    final opened = await widget.open(uri);
    if (!opened && mounted) showAppSnackBar(context, failure);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final report = _controller.report;
      if (report == null) {
        return AppPage(
          title: widget.project.isNotEmpty
              ? widget.project
              : 'Báo cáo thi công',
          subtitle: 'Báo cáo thi công gửi quý khách hàng',
          body: _controller.error.isNotEmpty && !_controller.isLoading
              ? AppEmptyState.error(
                  _controller.error,
                  onRetry: _controller.load,
                )
              : const AppLoading(),
        );
      }
      return AppPage(
        title: report.company.isNotEmpty ? report.company : 'Nhà thầu',
        subtitle: 'Báo cáo thi công gửi quý khách hàng',
        actions: [
          if (report.verified)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
              child: Icon(
                AccountIcons.verified,
                color: AppColors.of(context).accent,
                semanticLabel: 'Đã xác minh',
              ),
            ),
        ],
        bottom: _ContactBar(phone: report.phone, onOpen: _onOpen),
        body: RefreshIndicator(
          onRefresh: _controller.load,
          child: ListView(
            children: [
              OwnerReportLatest(
                report: report,
                stage: _controller.stage,
                photos: [for (final p in report.photos) _small(p)],
                onOpen: (i) => _onView(report.photos, i, report.takenAt),
              ),
              if (report.earlier.isNotEmpty) ...[
                ColoredBox(
                  color: AppColors.of(context).bg,
                  child: const SizedBox(height: AppSpace.s2),
                ),
                OwnerReportEarlier(
                  logs: report.earlier,
                  smallUrl: _small,
                  onOpen: (log, i) => _onView(log.photos, i, log.takenAt),
                ),
              ],
              const SizedBox(height: AppSpace.s4),
            ],
          ),
        ),
      );
    },
  );
}

/// Cuối trang: "Gọi nhà thầu" (viền) và "Nhắn Zalo"; không có SĐT thì khoá.
class _ContactBar extends StatelessWidget {
  const _ContactBar({required this.phone, required this.onOpen});

  final String phone;
  final Future<void> Function(Uri uri, String failure) onOpen;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.s3,
    children: [
      Expanded(
        child: AppButton(
          label: 'Gọi nhà thầu',
          icon: AccountIcons.call,
          variant: AppButtonVariant.outline,
          onPressed: phone.isEmpty
              ? null
              : () =>
                    onOpen(Uri(scheme: 'tel', path: phone), 'Không gọi được.'),
        ),
      ),
      Expanded(
        child: AppButton(
          label: 'Nhắn Zalo',
          icon: AccountIcons.chat,
          onPressed: phone.isEmpty
              ? null
              : () => onOpen(zaloUri(phone), 'Không mở được Zalo.'),
        ),
      ),
    ],
  );
}
