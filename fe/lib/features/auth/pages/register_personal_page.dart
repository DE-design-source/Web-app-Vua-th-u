import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/register_personal_controller.dart';
import 'package:buildmap/shared/layout/app_step_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bước 2/2 của tài khoản Cá nhân (thiết kế "4a. Cá nhân - thiết lập"): vào app nhà thầu ngay.
class RegisterPersonalPage extends StatefulWidget {
  const RegisterPersonalPage({
    super.key,
    required this.controller,
    this.name = '',
  });

  final RegisterPersonalController controller;

  /// Tên điền sẵn từ tài khoản vai trò khác của cùng SĐT.
  final String name;

  @override
  State<RegisterPersonalPage> createState() => _RegisterPersonalPageState();
}

class _RegisterPersonalPageState extends State<RegisterPersonalPage> {
  late final TextEditingController _name = TextEditingController(
    text: widget.name,
  );

  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.loadDivisions());
  }

  @override
  void dispose() {
    _name.dispose();
    widget.controller.dispose();
    super.dispose();
  }

  Future<void> _onSubmit({bool later = false}) async {
    FocusScope.of(context).unfocus();
    final ok = await widget.controller.submit(name: _name.text, later: later);
    if (!mounted) return;
    final controller = widget.controller;
    if (!ok) {
      if (controller.error.isNotEmpty) {
        showAppError(context, controller.error);
      } else if (controller.fields.isNotEmpty) {
        showAppError(context, 'Kiểm tra lại các ô báo đỏ.');
      } else if (controller.notice.isNotEmpty) {
        showAppSuccess(context, controller.notice);
      }
      return;
    }
    // Mở từ /login thì trang đăng nhập đã tự đóng cả trang này khi vào phiên.
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      showAppSuccess(context, 'Đã tạo tài khoản.');
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      return AppStepFrame(
        step: 2,
        total: 2,
        badge: 'Cá nhân',
        title: 'Vua thầu cần vài thông tin',
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            AppButton(
              label: 'Bắt đầu dùng',
              loading: controller.busy,
              onPressed: () => unawaited(_onSubmit()),
            ),
            AppLinkButton(
              label: 'Để sau',
              onPressed: controller.busy
                  ? null
                  : () => unawaited(_onSubmit(later: true)),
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
              error: controller.fields['name'],
              maxLength: 100,
              autofillHints: const [AutofillHints.name],
            ),
            const Row(
              children: [
                Expanded(child: AppText('Bạn đang cần gì?', strong: true)),
                AppText(
                  'Chọn nhiều',
                  size: AppTextSize.small,
                  tone: AppTone.muted,
                ),
              ],
            ),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (final need in personalNeeds)
                  AppFilterChip(
                    label: need,
                    selected: controller.isPicked(need),
                    onTap: () => controller.toggleNeed(need),
                  ),
              ],
            ),
            AppSelectField(
              label: 'Khu vực',
              options: controller.provinceNames,
              value: controller.province,
              placeholder: 'Chọn tỉnh, thành',
              onChanged: controller.setProvince,
            ),
            const AppAlert(
              'Thông tin này chỉ dùng để gợi ý nhà thầu phù hợp. Số điện '
              'thoại của bạn không hiện công khai.',
              tone: AppStatusTone.draft,
            ),
            if (controller.notice.isNotEmpty)
              AppAlert(controller.notice, tone: AppStatusTone.ok),
            if (controller.error.isNotEmpty)
              AppAlert(controller.error, tone: AppStatusTone.bad),
          ],
        ),
      );
    },
  );
}
