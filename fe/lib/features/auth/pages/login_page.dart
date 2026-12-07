import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/widgets/contractor_note.dart';
import 'package:buildmap/features/auth/widgets/role_card.dart';
import 'package:buildmap/shared/layout/app_login_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Đăng nhập: chọn Cộng tác viên hay Nhà thầu, rồi nhập SĐT (không mật khẩu).
class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.controller,
    this.initialPhone = '',
    this.notice = '',
    this.ntForm = '',
    this.autoSubmit = false,
  });

  final AuthController controller;
  final String initialPhone;
  final String notice;

  /// Link form đăng ký nhà thầu (`nt_form` của `/config`).
  final String ntForm;

  /// Link web `?as=...&phone=...`: có vai trò và SĐT thì đăng nhập luôn.
  final bool autoSubmit;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final TextEditingController _phone = TextEditingController(
    text: widget.initialPhone,
  );
  late String _lastText = _phone.text;

  @override
  void initState() {
    super.initState();
    _phone.addListener(_onPhoneChanged);
    if (widget.autoSubmit && _phone.text.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_onSubmit());
      });
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _onPhoneChanged() {
    if (_phone.text == _lastText) return;
    _lastText = _phone.text;
    widget.controller.clearNotes();
  }

  Future<void> _onSubmit([UserRole? as]) async {
    final role = as ?? widget.controller.role;
    if (role == null) return;
    FocusScope.of(context).unfocus();
    final outcome = await widget.controller.submitPhone(_phone.text, role);
    if (!mounted) return;
    switch (outcome) {
      case PhoneNotRegistered(:final phone) when role == UserRole.ctv:
        await Navigator.pushNamed(
          context,
          AppRoutes.register,
          arguments: phone,
        );
      case PhoneSignedIn() ||
          PhoneNotRegistered() ||
          PhoneWrongRole() ||
          PhoneFailed():
        return;
    }
  }

  Future<void> _onRegisterInApp(String phone) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.registerContractor,
      arguments: phone,
    );
  }

  Future<void> _onLarkForm() async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(widget.ntForm),
        mode: LaunchMode.externalApplication,
      );
    } on Exception {
      opened = false;
    }
    if (!opened && mounted) {
      showAppSnackBar(context, 'Không mở được form đăng ký nhà thầu.');
    }
  }

  @override
  Widget build(BuildContext context) => AppLoginFrame(
    title: 'Đăng nhập Vua Thầu Map',
    subtitle: 'Chọn bạn là Cộng tác viên hay Nhà thầu, rồi nhập số điện thoại.',
    child: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final auth = widget.controller;
        final role = auth.role;
        final note = auth.contractorNote;
        final switchTo = auth.switchTo;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s4,
          children: [
            if (widget.notice.isNotEmpty) AppAlert(widget.notice),
            const AppText('Bạn là', size: AppTextSize.large, strong: true),
            RolePicker(
              selected: role,
              onPick: auth.busy ? null : auth.pickRole,
            ),
            if (role == null)
              const AppText(
                'Chọn 1 trong 2 ô trên để tiếp tục.',
                tone: AppTone.muted,
              )
            else ...[
              AppTextField(
                label: 'Số điện thoại',
                controller: _phone,
                placeholder: '0901234567',
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                error: auth.fields['phone'],
                hint: role == UserRole.nhathau
                    ? 'Không cần mật khẩu. Dùng số điện thoại Vua Thầu đã cấp '
                          'cho công ty bạn.'
                    : 'Không cần mật khẩu. Chưa có tài khoản thì app chuyển '
                          'sang đăng ký.',
                onSubmitted: (_) => _onSubmit(),
              ),
              if (auth.error.isNotEmpty)
                AppAlert(auth.error, tone: AppStatusTone.bad),
              if (switchTo != null)
                AppButton(
                  label: switchTo == UserRole.nhathau
                      ? 'Chuyển sang Nhà thầu và đăng nhập'
                      : 'Chuyển sang Cộng tác viên và đăng nhập',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _onSubmit(switchTo),
                ),
              if (note != null)
                ContractorNote(
                  pending: note.ntPending,
                  onRegister: () => unawaited(_onRegisterInApp(note.phone)),
                  onLarkForm: widget.ntForm.isEmpty ? null : _onLarkForm,
                ),
              AppButton(
                label: 'Tiếp tục',
                loading: auth.busy,
                onPressed: _onSubmit,
              ),
            ],
          ],
        );
      },
    ),
  );
}
