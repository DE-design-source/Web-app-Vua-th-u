import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_account_controller.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/account_header_card.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/features/contractor/widgets/account_link_sheet.dart';
import 'package:buildmap/features/contractor/widgets/account_switch_tile.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/foundation.dart';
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
    if (mounted) await _controller.load();
  }

  Future<void> _onSharePortfolio() async {
    final url = await _controller.portfolioUrl();
    if (!mounted) return;
    if (url == null) {
      showAppSnackBar(context, _controller.error);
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
    if (ok) await widget.session.signOut();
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
      await widget.session.signOut();
    } else if (mounted) {
      showAppSnackBar(context, _controller.error);
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Cài đặt hồ sơ',
    band: true,
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final controller = _controller;
        final home = controller.home;
        if (home == null) {
          return controller.error.isNotEmpty && !controller.isLoading
              ? AppEmptyState.error(controller.error, onRetry: controller.load)
              : const AppLoading();
        }
        final profile = home.profile;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.s4),
            children: [
              AccountHeaderCard(
                name: controller.displayName,
                onTap: () => _onOpen(AppRoutes.ntProfile),
              ),
              const SizedBox(height: AppSpace.s5),
              const AppSectionHeader('ẢNH & THƯƠNG HIỆU', small: true),
              const SizedBox(height: AppSpace.s2),
              AppCard(
                child: Column(
                  children: [
                    AppListTile(
                      leading: AccountIcons.branding,
                      title: 'Logo trên ảnh',
                      subtitle: profile.hasLogo
                          ? 'Logo công ty'
                          : 'Thay bằng logo công ty bạn',
                      onTap: () => _onOpen(AppRoutes.ntLogo),
                    ),
                    AccountSwitchTile(
                      leading: AccountIcons.grid,
                      title: 'Lưới căn khung',
                      value: controller.cameraGrid,
                      onChanged: controller.setCameraGrid,
                    ),
                    if (!kIsWeb)
                      AccountSwitchTile(
                        leading: AccountIcons.download,
                        title: 'Lưu ảnh vào máy',
                        value: controller.saveToDevice,
                        onChanged: controller.setSaveToDevice,
                      ),
                    AppListTile(
                      leading: AccountIcons.share,
                      title: 'Chia sẻ hồ sơ năng lực',
                      onTap: controller.isSharing ? null : _onSharePortfolio,
                    ),
                  ],
                ),
              ),
              if (widget.onFeedback case final onFeedback?) ...[
                const SizedBox(height: AppSpace.s5),
                const AppSectionHeader('KHÁC', small: true),
                const SizedBox(height: AppSpace.s2),
                AppCard(
                  child: AppListTile(
                    leading: AccountIcons.support,
                    title: 'Hỗ trợ & góp ý',
                    onTap: onFeedback,
                  ),
                ),
              ],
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
