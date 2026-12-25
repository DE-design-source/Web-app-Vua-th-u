import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/features/account/widgets/account_bank_tile.dart';
import 'package:buildmap/features/account/widgets/account_location_tile.dart';
import 'package:buildmap/features/account/widgets/account_profile_card.dart';
import 'package:buildmap/features/account/widgets/account_rules_tile.dart';
import 'package:buildmap/features/account/widgets/account_save_tile.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({
    super.key,
    required this.session,
    required this.controller,
    this.unsent = '',
    this.location = const DeviceLocationService(),
    this.isWeb = kIsWeb,
  });

  final SessionController session;
  final AccountController controller;

  /// "2 ảnh" còn chưa gửi ở màn chụp đang mở bên dưới; đăng xuất, xoá tài khoản là mất.
  final String unsent;

  /// Công tắc "Định vị": xem máy đã bật định vị, cho phép vị trí chưa; bật thì hỏi quyền.
  final LocationService location;

  /// Web không mở được Cài đặt của máy: báo cách tự mở.
  final bool isWeb;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  @override
  void initState() {
    super.initState();
    // Phiên giữ bản lúc mở app: admin duyệt, đổi ngân hàng sau đó chưa có.
    unawaited(widget.controller.refresh());
    unawaited(widget.controller.loadSettings());
  }

  Future<void> _onSaveToDevice(bool on) async {
    final ok = await widget.controller.setSaveToDevice(on);
    if (!mounted) return;
    if (!ok) {
      showAppError(context, 'Chưa lưu được cài đặt, thử lại nhé.');
      return;
    }
    showAppSuccess(
      context,
      on ? 'Ảnh chụp sẽ lưu vào máy.' : 'Đã tắt lưu ảnh vào máy.',
    );
  }

  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  String get _unsentWarning => widget.unsent.isEmpty
      ? ''
      : 'Còn ${widget.unsent} chưa gửi ở màn chụp, sẽ mất. ';

  Future<void> _onLogout() async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'Đăng xuất?',
      message: '${_unsentWarning}Lần sau nhập lại số điện thoại để vào.',
      confirmLabel: 'Đăng xuất',
    );
    if (!ok || !mounted) return;
    showAppSuccess(context, 'Đã đăng xuất.');
    await widget.session.signOut();
  }

  Future<void> _onDelete() async {
    final owed = widget.session.me?.money.owed ?? 0;
    final ok = await showAppConfirmDialog(
      context,
      title: 'Xóa tài khoản?',
      message: owed > 0
          ? '${_unsentWarning}Bạn còn ${formatMoney(owed)} chưa thanh toán. Xóa rồi không lấy lại được thông tin cá nhân.'
          : '${_unsentWarning}Thông tin cá nhân sẽ bị xóa và không lấy lại được.',
      confirmLabel: 'Xóa tài khoản',
    );
    if (!ok) return;
    final deleted = await widget.controller.deleteAccount();
    final error = widget.controller.error;
    if (!deleted && error.isNotEmpty && mounted) showAppError(context, error);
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
            // Góp ý 16/12/2026: thẩm định viên = CTV + chức năng thẩm định; CTV thường không thấy.
            if (me.user.canAppraise) ...[
              const AppSectionHeader('Thẩm định'),
              const SizedBox(height: AppSpace.s3),
              AppListTile(
                large: true,
                leading: AppIcons.star,
                leadingTone: AppTone.accent,
                title: 'Thẩm định công trình',
                subtitle: 'Xem ảnh, chấm sao từng tiêu chí',
                onTap: () => unawaited(
                  Navigator.pushNamed(context, AppRoutes.appraisals),
                ),
              ),
              line,
            ],
            const AppSectionHeader('Thanh toán'),
            const SizedBox(height: AppSpace.s3),
            AccountBankTile(bank: me.bank),
            line,
            const AppSectionHeader('Máy ảnh'),
            const SizedBox(height: AppSpace.s3),
            AccountLocationTile(location: widget.location, isWeb: widget.isWeb),
            if (controller.canSaveToDevice && controller.settings != null)
              AccountSaveTile(
                value: controller.saveToDevice,
                onChanged: (on) => unawaited(_onSaveToDevice(on)),
              ),
            line,
            const AppSectionHeader('Tài khoản'),
            const SizedBox(height: AppSpace.s3),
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
            AppListTile(
              large: true,
              leading: AppIcons.chat,
              title: 'Hỗ trợ, hỏi đáp',
              subtitle: 'Cách dùng app, câu hỏi thường gặp',
              onTap: () =>
                  unawaited(Navigator.pushNamed(context, AppRoutes.support)),
            ),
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
