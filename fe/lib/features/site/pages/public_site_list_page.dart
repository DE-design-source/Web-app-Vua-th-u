import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/site/public_site_list_controller.dart';
import 'package:buildmap/features/site/public_site_list_model.dart';
import 'package:buildmap/features/site/widgets/public_site_card.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Trang chủ của khách (chưa đăng nhập): danh sách công trình CTV đã chụp, mới chụp trước.
/// Trang tự huỷ [controller] khi đóng.
class PublicSiteListPage extends StatefulWidget {
  const PublicSiteListPage({
    super.key,
    required this.controller,
    required this.onOpen,
    required this.onAccount,
    this.now = _clock,
  });

  final PublicSiteListController controller;

  /// Mở chi tiết công trình công khai theo mã.
  final ValueChanged<int> onOpen;

  /// Nút người: Cài đặt hồ sơ của khách (mời đăng nhập ở đó).
  final VoidCallback onAccount;
  final DateTime Function() now;

  static DateTime _clock() => DateTime.now().toUtc();

  @override
  State<PublicSiteListPage> createState() => _PublicSiteListPageState();
}

class _PublicSiteListPageState extends State<PublicSiteListPage> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.load());
  }

  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final data = controller.data;
      return AppPage(
        title: 'Vua Thầu Map',
        showLogo: true,
        subtitle: data == null
            ? null
            : '${data.points.length} công trình, mới chụp trước',
        actions: [
          AppIconButton(
            icon: AppIcons.account,
            label: 'Tài khoản và cài đặt',
            onPressed: widget.onAccount,
          ),
        ],
        body: controller.loading
            ? const AppLoading()
            : data == null
            ? AppEmptyState.error(controller.error, onRetry: controller.load)
            : _list(data),
      );
    },
  );

  Widget _list(PublicSiteListModel data) {
    final controller = widget.controller;
    final now = widget.now();
    return RefreshIndicator(
      onRefresh: controller.load,
      child: data.points.isEmpty
          ? ListView(
              children: const [
                AppEmptyState(title: 'Chưa có công trình nào được chụp'),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s4,
                AppSpace.s3,
                AppSpace.s4,
                AppSpace.s6,
              ),
              itemCount: data.points.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s5),
              itemBuilder: (context, i) {
                final site = data.points[i];
                return PublicSiteCard(
                  site: site,
                  coverUrl: controller.photoUrl(site.coverUrl),
                  staleDays: data.staleDays,
                  now: now,
                  onTap: () => widget.onOpen(site.id),
                );
              },
            ),
    );
  }
}
