import 'dart:async';

import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/register_ctv_controller.dart';
import 'package:buildmap/features/auth/widgets/register_ctv_form.dart';
import 'package:buildmap/shared/layout/app_step_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bước 2/2 tạo tài khoản Cộng tác viên (giống app cũ): họ tên, Cá nhân / Tổ đội, khu vực,
/// số nhà. Tài khoản nhận tiền hỏi ở lần nộp hồ sơ đầu tiên. Trang tự huỷ hai controller.
class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.controller,
    required this.picks,
    required this.config,
    required this.phone,
  });

  final AuthController controller;
  final RegisterCtvController picks;

  /// Giá mỗi căn hiện ở dòng giới thiệu.
  final AppConfigModel config;

  /// SĐT đã nhập ở màn đăng nhập; rỗng thì hiện ô nhập SĐT.
  final String phone;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  late final TextEditingController _phone = TextEditingController(
    text: widget.phone,
  );
  final TextEditingController _name = TextEditingController();
  final TextEditingController _company = TextEditingController();
  final TextEditingController _street = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(widget.picks.loadDivisions());
  }

  @override
  void dispose() {
    for (final c in [_phone, _name, _company, _street]) {
      c.dispose();
    }
    widget.controller.dispose();
    widget.picks.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    FocusScope.of(context).unfocus();
    final done = await widget.controller.register(
      widget.picks.input(
        name: _name.text,
        phone: _phone.text,
        company: _company.text,
        street: _street.text,
      ),
    );
    // Mở từ /login thì trang đăng nhập đã tự đóng cả trang này khi vào phiên.
    if (done && mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  void _onLater() => Navigator.popUntil(context, (route) => route.isFirst);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.controller, widget.picks]),
    builder: (context, _) {
      final auth = widget.controller;
      final fields = auth.fields;
      final config = widget.config;
      return AppStepFrame(
        step: 2,
        total: 2,
        badge: 'Cộng tác viên',
        title: 'Vua Thầu cần vài thông tin',
        subtitle:
            'Chụp ảnh công trình đang xây, mỗi căn được '
            '${formatMoney(config.priceMin)} – ${formatMoney(config.priceMore)}.',
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            AppButton(
              label: 'Bắt đầu dùng',
              loading: auth.busy,
              onPressed: _onSubmit,
            ),
            Center(
              child: AppLinkButton(
                label: 'Để sau',
                onPressed: auth.busy ? null : _onLater,
              ),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s4,
          children: [
            AppTextField(
              label: 'Họ và tên',
              controller: _name,
              placeholder: 'Nguyễn Văn A',
              error: fields['name'],
              maxLength: 100,
              autofillHints: const [AutofillHints.name],
            ),
            if (widget.phone.isEmpty || fields['phone'] != null)
              AppTextField(
                label: 'Số điện thoại',
                controller: _phone,
                error: fields['phone'],
                keyboardType: TextInputType.phone,
              ),
            RegisterCtvForm(
              picks: widget.picks,
              company: _company,
              street: _street,
              enabled: !auth.busy,
            ),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s2,
              children: [
                Icon(AppIcons.bank, size: AppFont.md),
                Expanded(
                  child: AppText(
                    'Tài khoản nhận tiền: app hỏi khi bạn nộp hồ sơ đầu tiên.',
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                  ),
                ),
              ],
            ),
            if (auth.error.isNotEmpty)
              AppAlert(auth.error, tone: AppStatusTone.bad),
          ],
        ),
      );
    },
  );
}
