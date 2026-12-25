import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/guest_sign_in.dart';
import 'package:buildmap/app/shell_tabs.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/capture_options.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/widgets/capture_pending_notices.dart';
import 'package:material_ui/material_ui.dart';

/// Màn chụp của khách và CTV; đăng nhập hoặc hết phiên giữa chừng thì thanh tab,
/// việc nhờ AI kiểm ảnh đổi theo phiên mới, ảnh đang giữ còn nguyên.
class CaptureRoute extends StatefulWidget {
  const CaptureRoute({
    super.key,
    required this.deps,
    required this.config,
    this.dossierId,
  });

  final AppDeps deps;
  final AppConfigModel config;

  /// Chụp thêm cho hồ sơ này (không có thanh tab); null là hồ sơ mới.
  final int? dossierId;

  @override
  State<CaptureRoute> createState() => _CaptureRouteState();
}

class _CaptureRouteState extends State<CaptureRoute> {
  /// [CapturePage] tự huỷ hai đối tượng này khi đóng.
  late final CaptureController _controller = CaptureController(
    repository: widget.deps.dossiers,
    location: widget.deps.location,
    maxPhotos: widget.config.maxPhotos,
    minPhotos: widget.config.minPhotos,
    maxVideos: widget.config.maxVideos,
    dossierId: widget.dossierId,
    checkPhotos: !_session.isGuest,
    pendingStore: widget.deps.pendingMedia,
  );

  /// Khách và CTV: lưu ảnh vào máy ngay khi chụp (mặc định bật, tắt ở Tài khoản).
  late final CaptureOptions _options = CaptureOptions(
    settings: widget.deps.captureSettings,
    gallery: widget.deps.gallery,
  );

  SessionController get _session => widget.deps.session;

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSession);
  }

  @override
  void dispose() {
    _session.removeListener(_onSession);
    super.dispose();
  }

  void _onSession() =>
      setState(() => _controller.checkPhotos = !_session.isGuest);

  Future<void> _onAccount(BuildContext context) async {
    final wasGuest = _session.isGuest;
    await Navigator.pushNamed(
      context,
      wasGuest ? AppRoutes.guestSettings : AppRoutes.account,
      arguments: _controller.mediaLabel,
    );
    final isContractor = _session.me?.user.isContractor ?? false;
    if (!wasGuest || !isContractor || !context.mounted) return;
    await closeCaptureForContractor(
      context,
      widget.deps,
      hasMedia: _controller.hasMedia,
    );
  }

  @override
  Widget build(BuildContext context) => CapturePendingNotices(
    controller: _controller,
    child: CapturePage(
      controller: _controller,
      options: _options,
      ensureSignedIn: (context) => guestSignIn(context, widget.deps),
      navBar: widget.dossierId == null
          ? shellNavBar(_session.isGuest ? mainNavTabs : ctvNavTabs)
          : null,
      onAccount: _onAccount,
      onQueued: _session.isGuest
          ? null
          : () => unawaited(widget.deps.outbox.send()),
    ),
  );
}
