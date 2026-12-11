import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/features/account/widgets/account_bank_tile.dart';
import 'package:buildmap/features/account/widgets/account_profile_card.dart';
import 'package:buildmap/features/account/widgets/account_rules_tile.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_role_switch_tile.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({
    super.key,
    required this.session,
    required this.controller,
  });

  final SessionController session;
  final AccountController controller;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  Future<void> _onLogout() async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'Đăng xuất?',
      message: 'Lần sau nhập lại số điện thoại để vào.',
      confirmLabel: 'Đăng xuất',
    );
    if (ok) await widget.session.signOut();
  }

  Future<void> _onDelete() async {
    final owed = widget.session.me?.money.owed ?? 0;
    final ok = await showAppConfirmDialog(
      context,
      title: 'Xóa tài khoản?',
      message: owed > 0
          ? 'Bạn còn ${formatMoney(owed)} chưa thanh toán. Xóa rồi không lấy lại được thông tin cá nhân.'
          : 'Thông tin cá nhân sẽ bị xóa và không lấy lại được.',
      confirmLabel: 'Xóa tài khoản',
    );
    if (ok) await widget.controller.deleteAccount();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Tài khoản',
    subtitle: 'Cộng tác viên',
    body: ListenableBuilder(
      listenable: Listenable.merge([widget.session, widget.controller]),
      builder: (context, _) {
        final me = widget.session.me;
        if (me == null) return const AppLoading();
        final controller = widget.controller;
        final line = Divider(
          height: AppSpace.s8,
          color: AppColors.of(context).border,
        );
        return ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s5,
            vertical: AppSpace.s6,
          ),
          children: [
            AccountProfileCard(user: me.user),
            const SizedBox(height: AppSpace.s8),
            if (controller.error.isNotEmpty) ...[
              AppAlert(controller.error, tone: AppStatusTone.bad),
              const SizedBox(height: AppSpace.s4),
            ],
            const AppSectionHeader('Thanh toán'),
            const SizedBox(height: AppSpace.s3),
            AccountBankTile(bank: me.bank),
            line,
            const AppSectionHeader('Tài khoản'),
            const SizedBox(height: AppSpace.s3),
            AppRoleSwitchTile(session: widget.session, large: true),
            AppListTile(
              large: true,
              leading: AppIcons.delete,
              title: 'Xoá tài khoản',
              subtitle: 'Xoá vĩnh viễn, không khôi phục được',
              onTap: controller.busy ? null : _onDelete,
            ),
            line,
            const AppSectionHeader('Hỗ trợ'),
            const SizedBox(height: AppSpace.s3),
            AccountRulesTile(config: widget.session.config),
            line,
            AppLinkButton(
              label: 'Đăng xuất',
              large: true,
              onPressed: _onLogout,
            ),
            const SizedBox(height: AppSpace.s4),
            const AppText(
              'Vua Thầu Map · phiên bản ${Env.appVersion}',
              size: AppTextSize.caption,
              tone: AppTone.muted,
              strong: true,
            ),
          ],
        );
      },
    ),
  );
}
