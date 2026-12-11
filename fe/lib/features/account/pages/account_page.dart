import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/features/account/widgets/account_bank_tile.dart';
import 'package:buildmap/features/account/widgets/account_delete_tile.dart';
import 'package:buildmap/features/account/widgets/account_profile_card.dart';
import 'package:buildmap/features/account/widgets/account_rules_tile.dart';
import 'package:buildmap/shared/layout/app_page.dart';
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
      message: 'Lần sau mở app, nhập số điện thoại là vào lại.',
      confirmLabel: 'Đăng xuất',
    );
    if (ok) await widget.session.signOut();
  }

  Future<void> _onDelete() async {
    final owed = widget.session.me?.money.owed ?? 0;
    final ok = await showAppConfirmDialog(
      context,
      title: 'Xoá vĩnh viễn tài khoản?',
      message:
          '${owed > 0 ? 'Bạn sẽ mất ${formatMoney(owed)} chưa được trả. ' : ''}'
          'Không khôi phục được.',
      confirmLabel: 'Xoá tài khoản',
    );
    if (ok) await widget.controller.deleteAccount();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Cài đặt tài khoản',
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
            const AppSectionHeader('Hỗ trợ'),
            const SizedBox(height: AppSpace.s3),
            AccountRulesTile(config: widget.session.config),
            line,
            const AppSectionHeader('Tài khoản'),
            const SizedBox(height: AppSpace.s3),
            AccountDeleteTile(
              owed: me.money.owed,
              onDelete: controller.busy ? null : _onDelete,
            ),
            AppRoleSwitchTile(session: widget.session, large: true),
            AppListTile(
              large: true,
              leading: AppIcons.logout,
              title: 'Đăng xuất',
              tone: AppTone.danger,
              trailing: const SizedBox.shrink(),
              onTap: _onLogout,
            ),
            const SizedBox(height: AppSpace.s4),
            const AppText(
              'Vua Thầu Map · phiên bản ${Env.appVersion}',
              size: AppTextSize.caption,
              tone: AppTone.subtle,
              align: TextAlign.center,
            ),
          ],
        );
      },
    ),
  );
}
