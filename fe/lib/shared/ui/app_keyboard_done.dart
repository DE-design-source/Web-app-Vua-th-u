import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Bàn phím số của iPhone không có phím "Xong": khi đang nhập ô số hoặc
/// số điện thoại, hiện một thanh "Xong" ngay trên bàn phím để đóng nó.
/// Bọc toàn app (MaterialApp.builder).
class AppKeyboardDone extends StatefulWidget {
  const AppKeyboardDone({super.key, required this.child});

  final Widget child;

  @override
  State<AppKeyboardDone> createState() => _AppKeyboardDoneState();
}

class _AppKeyboardDoneState extends State<AppKeyboardDone> {
  bool _numeric = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onFocus);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocus);
    super.dispose();
  }

  void _onFocus() {
    final numeric = _isNumericField(FocusManager.instance.primaryFocus);
    if (numeric != _numeric) setState(() => _numeric = numeric);
  }

  static bool _isNumericField(FocusNode? node) {
    final context = node?.context;
    if (context == null || !context.mounted) return false;
    final field = context.widget is EditableText
        ? context.widget as EditableText
        : context.findAncestorWidgetOfExactType<EditableText>();
    final type = field?.keyboardType.index;
    return type == TextInputType.number.index ||
        type == TextInputType.phone.index;
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final show = _numeric && keyboard > 0 && !kIsWeb;
    return Stack(
      children: [
        widget.child,
        if (show)
          Positioned(
            left: 0,
            right: 0,
            bottom: keyboard,
            child: const _DoneBar(),
          ),
      ],
    );
  }
}

class _DoneBar extends StatelessWidget {
  const _DoneBar();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.surfaceAlt,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.border)),
        ),
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s2),
        height: AppSize.controlSm + AppSpace.s1,
        child: Semantics(
          button: true,
          label: 'Xong, đóng bàn phím',
          child: InkWell(
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpace.s4,
                vertical: AppSpace.s2,
              ),
              child: ExcludeSemantics(
                child: AppText('Xong', tone: AppTone.link, strong: true),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
