import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_form_controller.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:material_ui/material_ui.dart';

/// Loại công trình, Tình trạng (+ Năm hoàn thành), Tiến độ khi sửa dự án đang thi công.
class FormDetails extends StatelessWidget {
  const FormDetails({super.key, required this.controller});

  static const String _done = 'Đã hoàn thành';
  static const String _running = 'Đang thi công';

  final ContractorFormController controller;

  @override
  Widget build(BuildContext context) {
    final busy = controller.isBusy;
    final done = controller.status == NtStatus.hoanThanh;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s5,
      children: [
        AppFieldFrame(
          label: 'Loại công trình',
          child: Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s2,
            children: [
              for (final kind in ntProjectKinds)
                AppFilterChip(
                  label: kind,
                  selected: controller.kind == kind,
                  onTap: () {
                    if (!busy) controller.toggleKind(kind);
                  },
                ),
            ],
          ),
        ),
        AppChoiceList(
          label: 'Tình trạng',
          inline: true,
          options: const [_done, _running],
          value: done ? _done : _running,
          enabled: !busy,
          onChanged: (v) => controller.setStatus(
            v == _done ? NtStatus.hoanThanh : NtStatus.dangThiCong,
          ),
        ),
        if (done)
          AppSelectField(
            label: 'Năm hoàn thành',
            options: [for (final y in controller.years) '$y'],
            value: '${controller.year}',
            enabled: !busy,
            onChanged: (v) {
              final year = int.tryParse(v);
              if (year != null) controller.setYear(year);
            },
          ),
        if (controller.isEditing && !done)
          AppFieldFrame(
            label: 'Tiến độ: ${controller.progress}%',
            child: Slider(
              value: controller.progress.toDouble(),
              max: 100,
              divisions: 20,
              label: '${controller.progress}%',
              onChanged: busy ? null : (v) => controller.setProgress(v.round()),
            ),
          ),
      ],
    );
  }
}
