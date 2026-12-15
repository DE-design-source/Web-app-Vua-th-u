import 'package:buildmap/features/dossier/dossier_kinds.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:material_ui/material_ui.dart';

/// Ô chọn loại công trình: hiện nhãn tiếng Việt, giữ khoá ("nha_pho") trong [value].
class DossierKindField extends StatelessWidget {
  const DossierKindField({
    super.key,
    required this.value,
    required this.onChanged,
    this.kinds = dossierKinds,
    this.error,
    this.enabled = true,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final List<DossierKind> kinds;
  final String? error;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // Khoá lạ (máy chủ thêm loại mới) vẫn hiện để không mất giá trị đang có.
    final options = [
      ...kinds,
      if (value.isNotEmpty && kinds.every((k) => k.key != value))
        DossierKind(value, value),
    ];
    final label = options.where((k) => k.key == value).firstOrNull?.label;
    return AppSelectField(
      label: 'Loại công trình',
      placeholder: 'Chọn loại công trình',
      options: [for (final k in options) k.label],
      value: label ?? '',
      error: error,
      enabled: enabled,
      onChanged: (picked) {
        final kind = options.where((k) => k.label == picked).firstOrNull;
        if (kind != null) onChanged(kind.key);
      },
    );
  }
}
