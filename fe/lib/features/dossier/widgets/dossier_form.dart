import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Giữ giá trị các ô thông tin công trình.
class DossierFormState {
  DossierFormState(DossierFields initial)
    : address = TextEditingController(text: initial.address),
      contractorName = TextEditingController(text: initial.contractorName),
      contractorPhone = TextEditingController(text: initial.contractorPhone),
      floors = TextEditingController(text: initial.floors?.toString() ?? ''),
      stage = ValueNotifier(initial.stage);

  final TextEditingController address;
  final TextEditingController contractorName;
  final TextEditingController contractorPhone;
  final TextEditingController floors;
  final ValueNotifier<String> stage;

  DossierFields get fields => DossierFields(
    address: address.text.trim(),
    contractorName: contractorName.text.trim(),
    contractorPhone: contractorPhone.text.trim(),
    floors: int.tryParse(floors.text),
    stage: stage.value,
  );

  /// Điền giá trị mới (AI vừa đọc xong) vào những ô người dùng chưa sửa.
  void refill(DossierFields before, DossierFields after) {
    void set(TextEditingController field, String old, String next) {
      if (field.text.trim() == old && next != old) field.text = next;
    }

    set(address, before.address, after.address);
    set(contractorName, before.contractorName, after.contractorName);
    set(contractorPhone, before.contractorPhone, after.contractorPhone);
    set(
      floors,
      before.floors?.toString() ?? '',
      after.floors?.toString() ?? '',
    );
    if (stage.value == before.stage) stage.value = after.stage;
  }

  /// Đưa mọi ô về bản máy chủ vừa lưu (đã chuẩn hoá SĐT, số tầng...).
  void reset(DossierFields saved) {
    address.text = saved.address;
    contractorName.text = saved.contractorName;
    contractorPhone.text = saved.contractorPhone;
    floors.text = saved.floors?.toString() ?? '';
    stage.value = saved.stage;
  }

  void dispose() {
    address.dispose();
    contractorName.dispose();
    contractorPhone.dispose();
    floors.dispose();
    stage.dispose();
  }
}

class DossierForm extends StatelessWidget {
  const DossierForm({
    super.key,
    required this.state,
    required this.stages,
    required this.errors,
    required this.enabled,
    this.aiFields = const {},
  });

  static const String _aiHint = 'AI đọc từ ảnh, kiểm tra lại';

  final DossierFormState state;
  final List<String> stages;
  final Map<String, String> errors;
  final bool enabled;

  /// Ô còn giữ giá trị AI đọc trên ảnh: hiện ghi chú để CTV kiểm tra lại.
  final Set<String> aiFields;

  String? _hint(String key) => aiFields.contains(key) ? _aiHint : null;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        AppTextField(
          label: 'Địa chỉ công trình',
          controller: state.address,
          placeholder: 'Số nhà, đường, phường, tỉnh',
          error: errors['address'],
          hint: _hint('address'),
          maxLines: 3,
          maxLength: 300,
          enabled: enabled,
        ),
        AppTextField(
          label: 'Số tầng',
          controller: state.floors,
          error: errors['floors'],
          hint: _hint('floors'),
          keyboardType: TextInputType.number,
          digitsOnly: true,
          maxLength: 3,
          enabled: enabled,
        ),
        ValueListenableBuilder(
          valueListenable: state.stage,
          builder: (context, value, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s1,
            children: [
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s1,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const AppText(
                    'Giai đoạn thi công',
                    size: AppTextSize.small,
                    strong: true,
                  ),
                  if (aiFields.contains('stage'))
                    const AppPill(
                      'AI đoán',
                      icon: AppIcons.sparkle,
                      tone: AppStatusTone.wait,
                    ),
                ],
              ),
              AppChoiceList(
                label: '',
                options: stages,
                value: value,
                error: errors['stage'],
                enabled: enabled,
                onChanged: (v) => state.stage.value = v,
              ),
            ],
          ),
        ),
        const AppText(
          'Nhà thầu (trên bảng hiệu, bạt che)',
          size: AppTextSize.small,
          tone: AppTone.muted,
          strong: true,
        ),
        AppTextField(
          label: 'Tên nhà thầu',
          controller: state.contractorName,
          placeholder: 'Theo bảng hiệu công trình',
          error: errors['contractorName'],
          hint: _hint('contractorName'),
          maxLength: 200,
          enabled: enabled,
        ),
        AppTextField(
          label: 'SĐT nhà thầu',
          controller: state.contractorPhone,
          error: errors['contractorPhone'],
          hint: _hint('contractorPhone'),
          keyboardType: TextInputType.phone,
          maxLength: 15,
          enabled: enabled,
        ),
      ],
    ),
  );
}
