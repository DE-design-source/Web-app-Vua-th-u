import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/contractor_site_controller.dart';
import 'package:buildmap/features/contractor/widgets/log_viewer.dart';
import 'package:buildmap/features/contractor/widgets/site_detail_body.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Chi tiết công trình Vua Thầu ghi nhận (CTV chụp, bảng hiệu ghi SĐT nhà thầu); chụp nhật ký cho công trình.
/// Công trình chỉ thành dự án khi gửi nhật ký đầu tiên; gửi xong trả `true`.
class ContractorSitePage extends StatefulWidget {
  const ContractorSitePage({
    super.key,
    required this.repo,
    required this.site,
    this.openUrl = openExternalUrl,
  });

  final ContractorRepository repo;
  final NtSite site;
  final NtUrlOpener openUrl;

  @override
  State<ContractorSitePage> createState() => _ContractorSitePageState();
}

class _ContractorSitePageState extends State<ContractorSitePage> {
  late final ContractorSiteController _controller = ContractorSiteController(
    widget.repo,
    widget.site,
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

  Future<void> _onShoot() async {
    final shot = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.ntCaptureForSite(widget.site.id),
      arguments: widget.site,
    );
    if (shot != true || !mounted) return;
    final route = ModalRoute.of(context);
    if (route == null) return;
    if (route.isCurrent) return Navigator.pop(context, true);
    // Gửi xong màn chụp đã thay bằng "Báo cáo cho khách hàng" đè lên đây:
    // chỉ gỡ trang công trình bên dưới, không đóng báo cáo.
    Navigator.removeRoute(context, route);
  }

  void _onOpen(int start) {
    final photos = _controller.photos;
    unawaited(
      showLogViewer(
        context,
        photos: photos,
        thumbs: photos,
        start: start,
        subtitle: _controller.detail?.address ?? '',
      ),
    );
  }

  Future<void> _onMap() async {
    final d = _controller.detail;
    if (d == null || !d.hasLocation) return;
    final opened = await widget.openUrl(
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': '${d.lat},${d.lng}',
      }),
    );
    if (!opened && mounted) {
      showAppError(context, 'Không mở được Google Maps.');
    }
  }

  /// Kéo tải lại lỗi khi đã có chi tiết: báo lỗi, giữ nội dung cũ.
  Future<void> _onRefresh() async {
    await _controller.load();
    final error = _controller.loadError;
    if (error.isNotEmpty && _controller.detail != null && mounted) {
      showAppError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final detail = _controller.detail;
      return AppPage(
        title: 'Chi tiết công trình',
        bottom: AppButton(
          label: 'Chụp nhật ký hôm nay',
          icon: AppIcons.camera,
          variant: AppButtonVariant.accent,
          onPressed: _onShoot,
        ),
        body: _controller.loading
            ? const AppLoading()
            : detail == null
            ? AppEmptyState.error(
                _controller.loadError,
                onRetry: _controller.load,
              )
            : RefreshIndicator(
                onRefresh: _onRefresh,
                color: AppColors.of(context).primary,
                child: SiteDetailBody(
                  detail: detail,
                  photos: _controller.photos,
                  onOpen: _onOpen,
                  onMap: _onMap,
                ),
              ),
      );
    },
  );
}
