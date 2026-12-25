import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_account_controller.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/account_header_card.dart';
import 'package:buildmap/features/contractor/widgets/account_link_sheet.dart';
import 'package:buildmap/features/contractor/widgets/account_settings_sections.dart';
import 'package:buildmap/features/contractor/widgets/account_verify_card.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Cài đặt của nhà thầu: hồ sơ công ty, logo trên ảnh, lưới camera, lưu ảnh vào máy, hồ sơ năng lực, đăng xuất.
class ContractorAccountPage extends StatefulWidget {
  const ContractorAccountPage({
    super.key,
    required this.repo,
    required this.session,
    this.settings = const DeviceContractorSettingsStore(),
    this.onFeedback,
    this.open = openExternalUrl,
    this.copy = copyToClipboard,
  });

  final ContractorRepository repo;
  final SessionController session;
  final ContractorSettingsStore settings;

  /// Mở "Hỗ trợ & góp ý" (nối từ app); null thì ẩn dòng này.
  final VoidCallback? onFeedback;
  final NtUrlOpener open;
  final NtClipboard copy;

  @override
  State<ContractorAccountPage> createState() => _ContractorAccountPageState();
}

class _ContractorAccountPageState extends State<ContractorAccountPage> {
  late final ContractorAccountController _controller =
      ContractorAccountController(widget.repo, widget.settings);

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onOpen(String route) async {
    await Navigator.pushNamed(context, route);
    if (mounted) await _onReload();
  }

  /// Đã có hồ sơ mà tải lại lỗi: báo, giữ nội dung cũ.
  Future<void> _onReload() async {
    await _controller.load();
    final error = _controller.error;
    if (mounted && _controller.home != null && error.isNotEmpty) {
      showAppError(context, error);
    }
  }

  void _onCameraGrid(bool on) =>
      unawaited(_onToggle(_controller.setCameraGrid(on), on, 'lưới căn khung'));

  void _onSaveToDevice(bool on) => unawaited(
    _onToggle(_controller.setSaveToDevice(on), on, 'lưu ảnh vào máy'),
  );

  Future<void> _onToggle(Future<bool> saving, bool on, String what) async {
    final ok = await saving;
    if (!mounted) return;
    if (ok) {
      showAppSuccess(context, on ? 'Đã bật $what.' : 'Đã tắt $what.');
    } else {
      showAppError(context, 'Không lưu được cài đặt $what. Thử lại.');
    }
  }

  Future<void> _onSharePortfolio() async {
    final url = await _controller.portfolioUrl();
    if (!mounted) return;
    if (url == null) {
      final error = _controller.error;
      if (error.isNotEmpty) showAppError(context, error);
      return;
    }
    await showAccountLinkSheet(
      context,
      title: 'Chia sẻ hồ sơ năng lực',
      url: url,
      text: _controller.portfolioText(url),
      open: widget.open,
      copy: widget.copy,
    );
  }

  Future<void> _onLogout() async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'Đăng xuất?',
      message: 'Lần sau mở app, nhập số điện thoại là vào lại.',
      confirmLabel: 'Đăng xuất',
      danger: false,
    );
    if (!ok || !mounted) return;
    // Báo trước khi đăng xuất: sau đó trang này đóng, câu báo vẫn còn trên trang đăng nhập.
    showAppSuccess(context, 'Đã đăng xuất.');
    await widget.session.signOut();
  }

  Future<void> _onDelete() async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'Xoá vĩnh viễn tài khoản?',
      message: 'Hồ sơ năng lực, link báo cáo gửi chủ nhà sẽ không mở được nữa. Không khôi phục được.',
      confirmLabel: 'Xoá tài khoản',
    );
    if (!ok) return;
    if (await _controller.deleteAccount()) {
      await widget.session.signOut(
        notice: SessionController.deletedNotice,
        forget: true,
      );
    } else if (mounted && _controller.error.isNotEmpty) {
      showAppError(context, _controller.error);
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Cài đặt hồ sơ',
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final controller = _controller;
        if (controller.home == null) {
          return controller.error.isNotEmpty && !controller.isLoading
              ? AppEmptyState.error(controller.error, onRetry: controller.load)
              : const AppLoading();
        }
        return RefreshIndicator(
          onRefresh: _onReload,
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.s4),
            children: [
              AccountHeaderCard(
                name: controller.displayName,
                onTap: () => _onOpen(AppRoutes.ntProfile),
              ),
              const SizedBox(height: AppSpace.s5),
              if (controller.profile?.verified == false) ...[
                AccountVerifyCard(
                  onAsk: () => _onOpen(AppRoutes.supportAsk('xac_minh')),
                ),
                const SizedBox(height: AppSpace.s5),
              ],
              AccountSettingsSections(
                controller: controller,
                onLogo: () => _onOpen(AppRoutes.ntLogo),
                onShare: controller.isSharing ? null : _onSharePortfolio,
                onCameraGrid: _onCameraGrid,
                onSaveToDevice: _onSaveToDevice,
                onFeedback: widget.onFeedback,
                onSupport: () => _onOpen(AppRoutes.support),
              ),
              const SizedBox(height: AppSpace.s6),
              AppButton(
                label: 'Đăng xuất',
                icon: AppIcons.logout,
                variant: AppButtonVariant.danger,
                onPressed: _onLogout,
              ),
              const SizedBox(height: AppSpace.s2),
              AppButton(
                label: 'Xoá tài khoản',
                variant: AppButtonVariant.ghost,
                loading: controller.isDeleting,
                onPressed: controller.isDeleting ? null : _onDelete,
              ),
              const SizedBox(height: AppSpace.s4),
              const AppText(
                'Vua Thầu Map · phiên bản ${Env.appVersion}',
                size: AppTextSize.caption,
                tone: AppTone.subtle,
                align: TextAlign.center,
              ),
            ],
          ),
        );
      },
    ),
  );
}
