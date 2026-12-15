import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:material_ui/material_ui.dart';

class BankPage extends StatefulWidget {
  const BankPage({super.key, required this.controller, required this.banks});

  final AccountController controller;
  final List<String> banks;

  @override
  State<BankPage> createState() => _BankPageState();
}

class _BankPageState extends State<BankPage> {
  final TextEditingController _number = TextEditingController();
  final TextEditingController _owner = TextEditingController();
  String _bank = '';

  @override
  void dispose() {
    _number.dispose();
    _owner.dispose();
    widget.controller.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _bank.isNotEmpty || _number.text.isNotEmpty || _owner.text.isNotEmpty;

  Future<void> _onSave() async {
    FocusScope.of(context).unfocus();
    final ok = await widget.controller.saveBank(
      name: _bank,
      number: _number.text.trim(),
      owner: _owner.text.trim(),
    );
    if (!mounted) return;
    if (!ok) {
      final error = widget.controller.error;
      return showAppError(
        context,
        error.isNotEmpty ? error : 'Chưa lưu được, kiểm tra lại các ô báo đỏ.',
      );
    }
    showAppSuccess(context, 'Đã lưu tài khoản nhận tiền.');
    Navigator.pop(context);
  }

  Future<void> _onLeave() async {
    if (widget.controller.busy) return;
    final leave =
        !_dirty ||
        await showAppConfirmDialog(
          context,
          title: 'Thoát khi chưa lưu?',
          message: 'Thông tin vừa nhập sẽ mất.',
          confirmLabel: 'Thoát',
        );
    if (leave && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      return PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _onLeave();
        },
        child: AppPage(
          title: 'Tài khoản nhận tiền',
          bottom: AppButton(
            label: 'Lưu tài khoản',
            loading: controller.busy,
            onPressed: _onSave,
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpace.s4),
            children: [
              const AppAlert(
                'Kiểm tra kỹ trước khi lưu. Đã lưu thì muốn đổi phải nhờ Vua Thầu.',
              ),
              const SizedBox(height: AppSpace.s4),
              AppSelectField(
                label: 'Ngân hàng',
                options: widget.banks,
                value: _bank,
                error: controller.fields['bankName'],
                onChanged: (v) => setState(() => _bank = v),
              ),
              const SizedBox(height: AppSpace.s4),
              AppTextField(
                label: 'Số tài khoản',
                controller: _number,
                error: controller.fields['bankNumber'],
                keyboardType: TextInputType.number,
                digitsOnly: true,
                maxLength: 20,
              ),
              const SizedBox(height: AppSpace.s4),
              AppTextField(
                label: 'Chủ tài khoản',
                controller: _owner,
                error: controller.fields['bankOwner'],
                upperCase: true,
                maxLength: 80,
              ),
              if (controller.error.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s4),
                AppAlert(controller.error, tone: AppStatusTone.bad),
              ],
            ],
          ),
        ),
      );
    },
  );
}
