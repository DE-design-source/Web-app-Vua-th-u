import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:buildmap/features/auth/widgets/contractor_address_fields.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/shared/layout/app_step_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nhà thầu tự đăng ký trong app: gửi xong vào app ngay.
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
      !widget.controller.signedIn &&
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
    // Mở từ /login thì trang đăng nhập đã tự đóng cả trang này khi vào phiên.
    if (widget.controller.signedIn &&
        mounted &&
        (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  void _onDone() => Navigator.popUntil(
    context,
    (route) => route.settings.name == AppRoutes.login || route.isFirst,
  );

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) unawaited(_onLeave());
    },
    child: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final sent = controller.sent.isNotEmpty;
        return AppStepFrame(
          step: 2,
          total: 2,
          badge: 'Doanh nghiệp',
          title: sent ? 'Đã gửi hồ sơ nhà thầu' : 'Hồ sơ nhà thầu',
          subtitle: sent
              ? null
              : 'Thông tin này hiện trên ảnh công trình và trang dự án',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s2,
            children: [
              if (sent)
                AppButton(label: 'Về màn đăng nhập', onPressed: _onDone)
              else ...[
                AppButton(
                  label: 'Hoàn tất',
                  loading: controller.busy,
                  onPressed: _onSubmit,
                ),
                const AppText(
                  'Bấm Hoàn tất là tài khoản nhà thầu có ngay, bạn vào app '
                  'luôn.',
                  size: AppTextSize.small,
                  tone: AppTone.muted,
                  align: TextAlign.center,
                ),
              ],
            ],
          ),
          child: sent
              ? AppCallout(
                  icon: AppIcons.check,
                  title: 'Đã gửi đăng ký',
                  message: controller.sent,
                )
              : _ContractorForm(
                  controller: controller,
                  name: _name,
                  phone: _phone,
                  company: _company,
                  street: _street,
                  showPhone: widget.phone.isEmpty,
                ),
        );
      },
    ),
  );
}

class _ContractorForm extends StatelessWidget {
  const _ContractorForm({
    required this.controller,
    required this.name,
    required this.phone,
    required this.company,
    required this.street,
    required this.showPhone,
  });

  final RegisterContractorController controller;
  final TextEditingController name;
  final TextEditingController phone;
  final TextEditingController company;
  final TextEditingController street;
  final bool showPhone;

  @override
  Widget build(BuildContext context) {
    final fields = controller.fields;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        AppTextField(
          label: 'Tên công ty',
          controller: company,
          placeholder: 'Công ty TNHH Xây dựng ...',
          error: fields['company'],
          maxLength: 200,
        ),
        const Row(
          children: [
            Expanded(child: AppText('Lĩnh vực nhận thầu', strong: true)),
            AppText('Chọn nhiều', size: AppTextSize.small, tone: AppTone.muted),
          ],
        ),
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
        const AppText('Khu vực hoạt động', strong: true),
        ContractorAddressFields(controller: controller),
        AppTextField(
          label: 'Số nhà, tên đường',
          controller: street,
          placeholder: 'VD: 12 Nguyễn Huệ',
          maxLength: 200,
        ),
        AppTextField(
          label: 'Họ tên người liên hệ',
          controller: name,
          placeholder: 'Nguyễn Văn A',
          error: fields['name'],
          maxLength: 100,
          autofillHints: const [AutofillHints.name],
        ),
        if (showPhone || fields['phone'] != null)
          AppTextField(
            label: 'Số điện thoại',
            controller: phone,
            placeholder: '0901234567',
            error: fields['phone'],
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
          ),
        if (controller.error.isNotEmpty)
          AppAlert(controller.error, tone: AppStatusTone.bad),
      ],
    );
  }
}
