import 'dart:async';

import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Mở màn chụp thì đưa ảnh, video chưa tải lên còn giữ trên máy về lại; báo khôi phục (xanh)
/// và lỗi lưu tạm (đỏ: hết chỗ, video quá lớn).
class CapturePendingNotices extends StatefulWidget {
  const CapturePendingNotices({
    super.key,
    required this.controller,
    required this.child,
  });

  final CaptureController controller;
  final Widget child;

  @override
  State<CapturePendingNotices> createState() => _CapturePendingNoticesState();
}

class _CapturePendingNoticesState extends State<CapturePendingNotices> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    unawaited(widget.controller.restorePending());
  }

  @override
  void dispose() {
    // Màn chụp (con) huỷ controller trước khung này.
    if (!widget.controller.closed) widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final notice = widget.controller.takeNotice();
    if (notice == null || !mounted) return;
    showAppSnackBar(
      context,
      notice.text,
      tone: notice.failed ? AppNoticeTone.error : AppNoticeTone.success,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
