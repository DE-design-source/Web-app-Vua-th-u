import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// Hỏi lại khi thoát biểu mẫu còn thay đổi chưa lưu.
class AccountUnsavedGuard extends StatelessWidget {
  const AccountUnsavedGuard({
    super.key,
    required this.dirty,
    required this.child,
  });

  final bool dirty;
  final Widget child;

  Future<void> _onPop(BuildContext context, bool didPop) async {
    if (didPop) return;
    final leave = await showAppConfirmDialog(
      context,
      title: 'Bỏ thay đổi?',
      message: 'Thay đổi chưa lưu sẽ mất.',
      confirmLabel: 'Bỏ thay đổi',
    );
    if (leave && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: !dirty,
    onPopInvokedWithResult: (didPop, _) => _onPop(context, didPop),
    child: child,
  );
}
