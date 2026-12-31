import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:buildmap/features/auth/widgets/contractor_register_form.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/shared/layout/app_step_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nhà thầu tự đăng ký trong app: gửi xong vào app ngay.
class RegisterContractorPage extends StatefulWidget {
  const RegisterContractorPage({
    super.key,
    required this.controller,
    this.phone = '',
    this.name = '',
    this.pickLogo,
  });

  final RegisterContractorController controller;
  final String phone;

  /// Tên điền sẵn từ tài khoản vai trò khác của cùng SĐT.
  final String name;

  /// Chọn logo từ thư viện ảnh; null thì không có ô logo.
  final Future<UploadFile?> Function()? pickLogo;

  @override
  State<RegisterContractorPage> createState() => _RegisterContractorPageState();
}

class _RegisterContractorPageState extends State<RegisterContractorPage> {
  late final TextEditingController _name = TextEditingController(
    text: widget.name,
  );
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
          _name.text.trim() != widget.name.trim() ||
          [_company, _street].any((c) => c.text.trim().isNotEmpty));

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

  Future<void> _onPickLogo() async {
    final pick = widget.pickLogo;
    if (pick == null) return;
    final UploadFile? file;
    try {
      file = await pick();
    } on Exception {
      if (mounted) showAppError(context, 'Không mở được thư viện ảnh.');
      return;
    }
    if (file != null) widget.controller.setLogo(file);
  }

  Future<void> _onSubmit() async {
    FocusScope.of(context).unfocus();
    // Vào phiên thì trang này có thể đã đóng: báo lỗi logo qua navigator gốc.
    final root = Navigator.of(context, rootNavigator: true).context;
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
    final controller = widget.controller;
    if (mounted && !controller.signedIn) {
      if (controller.error.isNotEmpty) {
        showAppError(context, controller.error);
      } else if (controller.fields.isNotEmpty) {
        showAppError(context, 'Kiểm tra lại các ô báo đỏ.');
      } else if (controller.sent.isNotEmpty) {
        showAppSuccess(context, 'Đã gửi hồ sơ nhà thầu.');
      }
    }
    final logoError = controller.logoError;
    if (logoError.isNotEmpty && root.mounted) {
      showAppError(
        root,
        'Chưa tải được logo ($logoError). Thêm lại ở Cài đặt > Logo trên ảnh.',
      );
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
              : ContractorRegisterForm(
                  controller: controller,
                  name: _name,
                  phone: _phone,
                  company: _company,
                  street: _street,
                  showPhone: widget.phone.isEmpty,
                  onPickLogo: widget.pickLogo == null ? null : _onPickLogo,
                ),
        );
      },
    ),
  );
}
