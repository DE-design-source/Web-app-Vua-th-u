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
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Cài đặt của nhà thầu: hồ sơ công ty, logo trên ảnh, hồ sơ năng lực, lưu ảnh vào máy, lưới camera, đăng xuất.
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
    title: 'Cài đặt',
    subtitle: 'Nhà thầu',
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
                phone: home.phone,
              ),
              const SizedBox(height: AppSpace.s5),
              const AppSectionHeader('Ảnh & thương hiệu', small: true),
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
                    AppListTile(
                      leading: AccountIcons.share,
                      title: 'Chia sẻ hồ sơ năng lực',
                      subtitle: 'Gửi link các dự án của bạn cho khách',
                      onTap: controller.isSharing ? null : _onSharePortfolio,
                    ),
                    if (!kIsWeb)
                      AccountSwitchTile(
                        leading: AccountIcons.download,
                        title: 'Lưu ảnh vào máy',
                        subtitle:
                            'Lưu ảnh nhật ký vào thư viện ảnh (album Vua Thầu)',
                        value: controller.saveToDevice,
                        onChanged: controller.setSaveToDevice,
                      ),
                    AccountSwitchTile(
                      leading: AccountIcons.grid,
                      title: 'Lưới căn khung',
                      subtitle:
                          'Hiện lưới chia ba trên camera để chụp thẳng, cân',
                      value: controller.cameraGrid,
                      onChanged: controller.setCameraGrid,
                    ),
                    if (widget.onFeedback case final onFeedback?)
                      AppListTile(
                        leading: AccountIcons.support,
                        title: 'Hỗ trợ & góp ý',
                        subtitle: 'Chấm điểm app, gửi góp ý cho Vua Thầu',
                        onTap: onFeedback,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              AppCard(
                child: AppListTile(
                  leading: AccountIcons.company,
                  title: 'Hồ sơ công ty',
                  subtitle: profile.company.isEmpty
                      ? 'Tên công ty, khu vực, số năm, nhận làm'
                      : profile.company,
                  onTap: () => _onOpen(AppRoutes.ntProfile),
                ),
              ),
              const SizedBox(height: AppSpace.s6),
              AppButton(
                label: 'Đăng xuất',
                variant: AppButtonVariant.secondary,
                onPressed: _onLogout,
              ),
              const SizedBox(height: AppSpace.s2),
              AppButton(
                label: 'Xoá tài khoản',
                variant: AppButtonVariant.danger,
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
