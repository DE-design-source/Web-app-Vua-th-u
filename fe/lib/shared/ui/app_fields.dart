import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Nhãn phía trên, lỗi ngay dưới ô nhập.
class AppFieldFrame extends StatelessWidget {
  const AppFieldFrame({
    super.key,
    required this.label,
    required this.child,
    this.error,
    this.hint,
  });

  final String label;
  final Widget child;
  final String? error;
  final String? hint;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s1,
    children: [
      if (label.isNotEmpty)
        AppText(label, size: AppTextSize.small, strong: true),
      child,
      if (error != null)
        AppText(error!, size: AppTextSize.caption, tone: AppTone.danger)
      else if (hint != null)
        AppText(hint!, size: AppTextSize.caption, tone: AppTone.muted),
    ],
  );
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.placeholder,
    this.error,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.enabled = true,
    this.digitsOnly = false,
    this.upperCase = false,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.prefix,
  });

  final String label;
  final TextEditingController controller;
  final String? placeholder;
  final String? error;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final bool enabled;
  final bool digitsOnly;
  final bool upperCase;
  final List<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Chữ cố định đầu ô, ví dụ "+84 ".
  final String? prefix;

  @override
  Widget build(BuildContext context) => AppFieldFrame(
    label: label,
    error: error,
    hint: hint,
    child: Semantics(
      label: label.isEmpty ? placeholder : label,
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        maxLines: maxLines,
        autofillHints: autofillHints,
        textCapitalization: upperCase
            ? TextCapitalization.characters
            : TextCapitalization.sentences,
        inputFormatters: [
          if (digitsOnly) FilteringTextInputFormatter.digitsOnly,
          if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ],
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: placeholder,
          prefixIcon: switch (prefix) {
            final p? => _Prefix(p.trim()),
            null => null,
          },
        ),
      ),
    ),
  );
}

/// Chữ cố định đầu ô (như "+84") kèm vạch ngăn, luôn hiện kể cả khi ô trống.
class _Prefix extends StatelessWidget {
  const _Prefix(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpace.s4,
        end: AppSpace.s3,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s3,
        children: [
          AppText(text, tone: AppTone.muted, strong: true),
          Container(width: 1, height: AppSpace.s5, color: c.border),
        ],
      ),
    );
  }
}

/// Danh sách lựa chọn một: mỗi lựa chọn một ô có nút tròn, ô đang chọn viền xanh.
class AppChoiceList extends StatelessWidget {
  const AppChoiceList({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.error,
    this.enabled = true,
    this.inline = false,
  });

  final String label;
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  final String? error;
  final bool enabled;

  /// Các ô nằm cạnh nhau trên một hàng.
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tiles = [
      for (final option in options)
        Material(
          color: option == value ? c.primaryTint : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: option == value ? c.primary : c.field),
          ),
          clipBehavior: Clip.antiAlias,
          child: RadioListTile<String>(
            value: option,
            enabled: enabled,
            dense: true,
            activeColor: c.primary,
            contentPadding: inline
                ? const EdgeInsetsDirectional.only(end: AppSpace.s2)
                : null,
            title: AppText(
              option,
              strong: option == value,
              tone: option == value ? AppTone.link : AppTone.normal,
              maxLines: 1,
            ),
          ),
        ),
    ];
    return AppFieldFrame(
      label: label,
      error: error,
      child: RadioGroup<String>(
        groupValue: options.contains(value) ? value : null,
        onChanged: (v) {
          if (enabled && v != null) onChanged(v);
        },
        child: inline
            ? Row(
                spacing: AppSpace.s2,
                children: [for (final t in tiles) Expanded(child: t)],
              )
            : Column(spacing: AppSpace.s2, children: tiles),
      ),
    );
  }
}

class AppSelectField extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.placeholder = 'Chọn',
    this.error,
    this.enabled = true,
  });

  final String label;
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  final String placeholder;
  final String? error;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppFieldFrame(
    label: label,
    error: error,
    child: Semantics(
      label: label,
      child: DropdownButtonFormField<String>(
        key: ValueKey(value),
        initialValue: options.contains(value) ? value : null,
        isExpanded: true,
        hint: Text(placeholder),
        items: [
          for (final option in options)
            DropdownMenuItem(
              value: option,
              child: Text(option, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: enabled ? (v) => onChanged(v ?? '') : null,
      ),
    ),
  );
}
