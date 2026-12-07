import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/shared/layout/app_login_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.controller,
    required this.phone,
    required this.banks,
  });

  final AuthController controller;
  final String phone;
  final List<String> banks;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  late final TextEditingController _phone = TextEditingController(
    text: widget.phone,
  );
  final TextEditingController _name = TextEditingController();
  final TextEditingController _province = TextEditingController();
  final TextEditingController _number = TextEditingController();
  final TextEditingController _owner = TextEditingController();
  String _bank = '';

  @override
  void dispose() {
    for (final c in [_phone, _name, _province, _number, _owner]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _onSubmit() async {
    FocusScope.of(context).unfocus();
    final done = await widget.controller.register(
      RegisterInput(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        province: _province.text.trim(),
        bankName: _bank,
        bankNumber: _number.text.trim(),
        bankOwner: _owner.text.trim(),
      ),
    );
    // Mở từ /login thì trang đăng nhập đã tự đóng cả trang này khi vào phiên.
    if (done && mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) => AppLoginFrame(
    title: 'Tạo tài khoản',
    subtitle: 'Cộng tác viên Vua Thầu Map',
    child: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final fields = widget.controller.fields;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s4,
          children: [
            AppTextField(
              label: 'Họ và tên',
              controller: _name,
              error: fields['name'],
              maxLength: 100,
              autofillHints: const [AutofillHints.name],
            ),
            AppTextField(
              label: 'Số điện thoại',
              controller: _phone,
              error: fields['phone'],
              keyboardType: TextInputType.phone,
            ),
            AppTextField(
              label: 'Tỉnh thành (không bắt buộc)',
              controller: _province,
              error: fields['province'],
              maxLength: 100,
            ),
            const AppText('Tài khoản nhận tiền', strong: true),
            const AppText(
              'Có thể bỏ trống và thêm sau. Đã lưu thì muốn đổi phải nhờ Vua Thầu.',
              size: AppTextSize.small,
              tone: AppTone.muted,
            ),
            AppSelectField(
              label: 'Ngân hàng',
              options: widget.banks,
              value: _bank,
              error: fields['bankName'],
              onChanged: (v) => setState(() => _bank = v),
            ),
            AppTextField(
              label: 'Số tài khoản',
              controller: _number,
              error: fields['bankNumber'],
              keyboardType: TextInputType.number,
              digitsOnly: true,
              maxLength: 20,
            ),
            AppTextField(
              label: 'Chủ tài khoản',
              controller: _owner,
              error: fields['bankOwner'],
              upperCase: true,
              maxLength: 80,
            ),
            if (widget.controller.error.isNotEmpty)
              AppAlert(widget.controller.error, tone: AppStatusTone.bad),
            AppButton(
              label: 'Đăng ký',
              loading: widget.controller.busy,
              onPressed: _onSubmit,
            ),
          ],
        );
      },
    ),
  );
}
