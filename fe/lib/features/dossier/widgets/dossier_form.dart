import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_kinds.dart';
import 'package:buildmap/features/dossier/widgets/dossier_kind_field.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Giữ giá trị các ô thông tin công trình.
class DossierFormState {
  DossierFormState(DossierFields initial)
    : address = TextEditingController(text: initial.address),
      contractorName = TextEditingController(text: initial.contractorName),
      contractorPhone = TextEditingController(text: initial.contractorPhone),
      floors = TextEditingController(text: initial.floors?.toString() ?? ''),
      stage = ValueNotifier(initial.stage),
      kind = ValueNotifier(initial.kind);

  final TextEditingController address;
  final TextEditingController contractorName;
  final TextEditingController contractorPhone;
  final TextEditingController floors;
  final ValueNotifier<String> stage;
  final ValueNotifier<String> kind;

  /// Gắn vào ô loại công trình và số tầng để cuộn tới khi chặn gửi duyệt.
  final GlobalKey kindKey = GlobalKey();
  final GlobalKey floorsKey = GlobalKey();

  DossierFields get fields => DossierFields(
    address: address.text.trim(),
    contractorName: contractorName.text.trim(),
    contractorPhone: contractorPhone.text.trim(),
    floors: int.tryParse(floors.text),
    stage: stage.value,
    kind: kind.value,
  );

  /// Cuộn tới ô đầu tiên còn lỗi trong [errors] (loại công trình rồi số tầng).
  void reveal(Map<String, String> errors) {
    final key = errors.containsKey('kind')
        ? kindKey
        : errors.containsKey('floors')
        ? floorsKey
        : null;
    final target = key?.currentContext;
    if (target == null) return;
    unawaited(
      Scrollable.ensureVisible(
        target,
        alignment: 0.2,
        duration: const Duration(milliseconds: 300),
      ),
    );
  }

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
    if (kind.value == before.kind) kind.value = after.kind;
  }

  /// Đưa mọi ô về bản máy chủ vừa lưu (đã chuẩn hoá SĐT, số tầng...).
  void reset(DossierFields saved) {
    address.text = saved.address;
    contractorName.text = saved.contractorName;
    contractorPhone.text = saved.contractorPhone;
    floors.text = saved.floors?.toString() ?? '';
    stage.value = saved.stage;
    kind.value = saved.kind;
  }

  void dispose() {
    address.dispose();
    contractorName.dispose();
    contractorPhone.dispose();
    floors.dispose();
    stage.dispose();
    kind.dispose();
  }
}

class DossierForm extends StatelessWidget {
  const DossierForm({
    super.key,
    required this.state,
    required this.stages,
    required this.errors,
    required this.enabled,
    this.kinds = dossierKinds,
    this.aiFields = const {},
  });

  static const String _aiHint = 'AI đọc từ ảnh, kiểm tra lại cho đúng.';

  final DossierFormState state;
  final List<String> stages;
  final List<DossierKind> kinds;
  final Map<String, String> errors;
  final bool enabled;

  /// Ô còn giữ giá trị AI đọc trên ảnh: hiện ghi chú để CTV kiểm tra lại.
  final Set<String> aiFields;

  String? _hint(String key) => aiFields.contains(key) ? _aiHint : null;

  @override
  Widget build(BuildContext context) => AppCard(
    title: 'Thông tin công trình',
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
        ValueListenableBuilder(
          key: state.kindKey,
          valueListenable: state.kind,
          builder: (context, value, _) => DossierKindField(
            value: value,
            kinds: kinds,
            error: errors['kind'],
            enabled: enabled,
            onChanged: (v) => state.kind.value = v,
          ),
        ),
        AppTextField(
          key: state.floorsKey,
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
          builder: (context, value, _) => AppChoiceList(
            label: 'Giai đoạn thi công',
            options: stages,
            value: value,
            error: errors['stage'],
            enabled: enabled,
            onChanged: (v) => state.stage.value = v,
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
