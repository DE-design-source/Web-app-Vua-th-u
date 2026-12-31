import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/validators.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/widgets/contractor_note.dart';
import 'package:buildmap/features/auth/widgets/login_role_tiles.dart';
import 'package:buildmap/shared/layout/app_login_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Đăng nhập hoặc tạo tài khoản chỉ bằng SĐT (chưa có OTP): có tài khoản thì vào luôn,
/// chưa có thì sang bước chọn vai trò.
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

  /// Link web `?as=...&phone=...`: có SĐT thì đăng nhập luôn.
  final bool autoSubmit;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final TextEditingController _phone = TextEditingController(
    text: widget.initialPhone,
  );
  late String _lastText = _phone.text;
  bool _isPushing = false;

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

  Future<void> _onSubmit() async {
    FocusScope.of(context).unfocus();
    final outcome = await widget.controller.submitPhone(
      withVietnamCode(_phone.text),
    );
    if (!mounted) return;
    final failure = widget.controller.failure;
    if (outcome is PhoneFailed || outcome is PhoneWrongRole) {
      if (failure.isNotEmpty) showAppError(context, failure);
      return;
    }
    if (outcome case PhoneNotRegistered(
      :final phone,
      :final name,
      ntPending: false,
    )) {
      await Navigator.pushNamed(
        context,
        AppRoutes.registerRole,
        arguments: RegisterArgs(phone, name: name),
      );
    }
  }

  /// Bấm hai lần "Đăng ký nhà thầu trong app" chỉ mở một trang.
  Future<void> _onRegisterContractor(String phone) async {
    if (_isPushing) return;
    _isPushing = true;
    try {
      await Navigator.pushNamed(
        context,
        AppRoutes.registerContractor,
        arguments: phone,
      );
    } finally {
      _isPushing = false;
    }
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
      showAppError(context, 'Không mở được form đăng ký nhà thầu.');
    }
  }

  @override
  Widget build(BuildContext context) => AppLoginFrame(
    title: 'Đăng nhập hoặc tạo tài khoản',
    subtitle:
        'Nhập số điện thoại. Nếu chưa có tài khoản, hệ thống sẽ tạo mới '
        'cho bạn.',
    below: const Row(
      spacing: AppSpace.s2,
      children: [
        Icon(AppIcons.lock, size: AppFont.md),
        Expanded(
          child: AppText(
            'Số điện thoại chỉ dùng để xác thực, không chia sẻ cho bên thứ ba',
            size: AppTextSize.small,
            tone: AppTone.muted,
          ),
        ),
      ],
    ),
    footer: const AppText(
      'Tiếp tục nghĩa là bạn đồng ý với Điều khoản sử dụng và '
      'Chính sách bảo mật',
      size: AppTextSize.small,
      tone: AppTone.muted,
      align: TextAlign.center,
    ),
    child: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final auth = widget.controller;
        final note = auth.contractorNote;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s4,
          children: [
            if (widget.notice.isNotEmpty) AppAlert(widget.notice),
            LoginRoleTiles(
              selected: switch (auth.role) {
                UserRole.nhathau => UserRole.nhathau,
                UserRole.appraiser => UserRole.appraiser,
                _ => UserRole.ctv,
              },
              onPick: auth.busy ? null : auth.pickRole,
            ),
            // Thẩm định viên (ô trên, link web `as=thamdinh`, lần trước).
            if (auth.role == UserRole.appraiser)
              const AppAlert(
                'Đăng nhập thẩm định viên: dùng số cộng tác viên đã được '
                'admin bật quyền thẩm định.',
                tone: AppStatusTone.done,
              ),
            AppTextField(
              label: 'Số điện thoại',
              controller: _phone,
              prefix: '+84 ',
              placeholder: '912 345 678',
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              error: auth.fields['phone'],
              onSubmitted: (_) => _onSubmit(),
            ),
            if (auth.error.isNotEmpty)
              AppAlert(auth.error, tone: AppStatusTone.bad),
            if (note != null)
              ContractorNote(
                pending: note.ntPending,
                onRegister: () => unawaited(_onRegisterContractor(note.phone)),
                onLarkForm: widget.ntForm.isEmpty ? null : _onLarkForm,
              ),
            AppButton(
              label: 'Tiếp tục',
              loading: auth.busy,
              onPressed: _onSubmit,
            ),
          ],
        );
      },
    ),
  );
}
