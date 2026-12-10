import 'dart:async';

import 'package:buildmap/features/site/public_site_controller.dart';
import 'package:buildmap/features/site/public_site_model.dart';
import 'package:buildmap/features/site/widgets/public_photo_viewer.dart';
import 'package:buildmap/features/site/widgets/public_site_body.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/layout/app_viewer_frame.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Chi tiết công trình công khai: ảnh đã che SĐT, giai đoạn, nhà thầu; không SĐT, không CTV.
class PublicSitePage extends StatefulWidget {
  const PublicSitePage({
    super.key,
    required this.controller,
    required this.openUrl,
    this.onLogin,
    this.now = _clock,
  });

  final PublicSiteController controller;

  /// Mở link bằng app ngoài; false khi máy không mở được.
  final Future<bool> Function(Uri uri) openUrl;

  /// Khách: mời đăng nhập; null khi đã đăng nhập.
  final VoidCallback? onLogin;
  final DateTime Function() now;

  static DateTime _clock() => DateTime.now().toUtc();

  @override
  State<PublicSitePage> createState() => _PublicSitePageState();
}

class _PublicSitePageState extends State<PublicSitePage> {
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

  Future<void> _onMaps(double lat, double lng) async {
    final opened = await widget.openUrl(
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': '$lat,$lng',
      }),
    );
    if (!opened && mounted) showAppSnackBar(context, 'Không mở được bản đồ');
  }

  void _onPhoto(PublicSiteDetailModel site, int index) => unawaited(
    showAppViewer(
      context,
      (_) => PublicPhotoViewer(
        urls: [for (final p in site.photos) widget.controller.photoUrl(p.path)],
        start: index,
        subtitle: site.address,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final site = controller.data;
      return AppPage(
        title: 'Chi tiết công trình',
        body: controller.loading
            ? const AppLoading()
            : site == null
            ? AppEmptyState.error(controller.error, onRetry: controller.load)
            : PublicSiteBody(
                site: site,
                photoUrl: controller.photoUrl,
                now: widget.now(),
                onPhoto: (i) => _onPhoto(site, i),
                onMaps: switch ((site.lat, site.lng)) {
                  (final double lat, final double lng) => () => unawaited(
                    _onMaps(lat, lng),
                  ),
                  _ => null,
                },
                onLogin: widget.onLogin,
              ),
      );
    },
  );
}
