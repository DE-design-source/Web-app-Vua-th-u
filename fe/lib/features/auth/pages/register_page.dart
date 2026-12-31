import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/shared/layout/app_step_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bước 2/2 tạo tài khoản Cộng tác viên: họ tên, khu vực. Ngân hàng thêm sau ở Tài khoản.
class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.controller,
    required this.phone,
    this.name = '',
  });

  final AuthController controller;

  /// Tên điền sẵn từ tài khoản vai trò khác của cùng SĐT.
  final String name;

  /// SĐT đã nhập ở màn đăng nhập; rỗng thì hiện ô nhập SĐT.
  final String phone;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  late final TextEditingController _phone = TextEditingController(
    text: widget.phone,
  );
  late final TextEditingController _name = TextEditingController(
    text: widget.name,
  );
  final TextEditingController _province = TextEditingController();

  @override
  void dispose() {
    for (final c in [_phone, _name, _province]) {
      c.dispose();
    }
    widget.controller.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    FocusScope.of(context).unfocus();
    final done = await widget.controller.register(
      RegisterInput(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        province: _province.text.trim(),
      ),
    );
    if (!mounted) return;
    final auth = widget.controller;
    if (!done && auth.error.isNotEmpty) {
      return showAppError(context, auth.error);
    }
    if (!done && auth.fields.isNotEmpty) {
      return showAppError(context, 'Kiểm tra lại các ô báo đỏ.');
    }
    // Mở từ /login thì trang đăng nhập đã tự đóng cả trang này khi vào phiên.
    if (done && (ModalRoute.of(context)?.isCurrent ?? false)) {
      showAppSuccess(context, 'Đã tạo tài khoản.');
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  /// Dừng ở màn đăng nhập: dưới nó có thể là màn chụp còn ảnh chưa gửi.
  void _onLater() => Navigator.popUntil(
    context,
    (route) => route.settings.name == AppRoutes.login || route.isFirst,
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final auth = widget.controller;
      final fields = auth.fields;
      return AppStepFrame(
        step: 2,
        total: 2,
        badge: 'Cộng tác viên',
        title: 'Vua Thầu cần vài thông tin',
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
            AppTextField(
              label: 'Khu vực',
              controller: _province,
              placeholder: 'TP. Hồ Chí Minh',
              error: fields['province'],
              maxLength: 100,
            ),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s2,
              children: [
                Icon(AppIcons.lock, size: AppFont.md),
                Expanded(
                  child: AppText(
                    'Số điện thoại của bạn không hiện công khai.',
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
