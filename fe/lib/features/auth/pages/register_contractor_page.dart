import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:buildmap/features/auth/widgets/contractor_address_fields.dart';
import 'package:buildmap/shared/layout/app_login_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nhà thầu tự đăng ký trong app: gửi xong chờ Vua Thầu xác minh.
class RegisterContractorPage extends StatefulWidget {
  const RegisterContractorPage({
    super.key,
    required this.controller,
    this.phone = '',
  });

  final RegisterContractorController controller;
  final String phone;

  @override
  State<RegisterContractorPage> createState() => _RegisterContractorPageState();
}

class _RegisterContractorPageState extends State<RegisterContractorPage> {
  final TextEditingController _name = TextEditingController();
  late final TextEditingController _phone = TextEditingController(
    text: widget.phone,
  );
  final TextEditingController _company = TextEditingController();
  final TextEditingController _street = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.loadDivisions());
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _company, _street]) {
      c.dispose();
    }
    widget.controller.dispose();
    super.dispose();
  }

  bool get _dirty =>
      widget.controller.sent.isEmpty &&
      (widget.controller.hasPicks ||
          _phone.text != widget.phone ||
          [_name, _company, _street].any((c) => c.text.trim().isNotEmpty));

  Future<void> _onLeave() async {
    final leave =
        !_dirty ||
        await showAppConfirmDialog(
          context,
          title: 'Thoát đăng ký nhà thầu?',
          message: 'Thông tin vừa nhập sẽ mất.',
          confirmLabel: 'Thoát',
        );
    if (leave && mounted) Navigator.pop(context);
  }

  Future<void> _onSubmit() async {
    FocusScope.of(context).unfocus();
    await widget.controller.submit(
      name: _name.text,
      phone: _phone.text,
      company: _company.text,
      street: _street.text,
    );
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) unawaited(_onLeave());
    },
    child: AppLoginFrame(
      title: 'Đăng ký nhà thầu',
      subtitle:
          'Đăng dự án, chụp nhật ký thi công, gửi báo cáo cho chủ nhà. '
          'Vua Thầu xác minh rồi cấp tài khoản.',
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final controller = widget.controller;
          if (controller.sent.isNotEmpty) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s4,
              children: [
                AppCallout(
                  icon: AppIcons.check,
                  title: 'Đã gửi đăng ký',
                  message: controller.sent,
                ),
                AppButton(
                  label: 'Về màn đăng nhập',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            );
          }
          final fields = controller.fields;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              AppTextField(
                label: 'Họ tên',
                controller: _name,
                placeholder: 'Nguyễn Văn A',
                error: fields['name'],
                maxLength: 100,
                autofillHints: const [AutofillHints.name],
              ),
              AppTextField(
                label: 'Số điện thoại',
                controller: _phone,
                placeholder: '0901234567',
                error: fields['phone'],
                hint: 'Xác minh xong, nhập số này là vào app.',
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
              ),
              AppTextField(
                label: 'Tên công ty',
                controller: _company,
                placeholder: 'Công ty TNHH Xây dựng ...',
                error: fields['company'],
                maxLength: 200,
              ),
              const AppText('Hạng mục thực hiện', strong: true),
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s2,
                children: [
                  for (final c in contractorCategories)
                    AppFilterChip(
                      label: c,
                      selected: controller.isPicked(c),
                      onTap: () => controller.toggleCategory(c),
                    ),
                ],
              ),
              ContractorAddressFields(controller: controller),
              AppTextField(
                label: 'Số nhà, tên đường',
                controller: _street,
                placeholder: 'VD: 12 Nguyễn Huệ',
                maxLength: 200,
              ),
              if (controller.error.isNotEmpty)
                AppAlert(controller.error, tone: AppStatusTone.bad),
              AppButton(
                label: 'Gửi đăng ký nhà thầu',
                loading: controller.busy,
                onPressed: _onSubmit,
              ),
            ],
          );
        },
      ),
    ),
  );
}
