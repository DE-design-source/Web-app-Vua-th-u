import 'dart:async';

import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Mở màn chụp nhật ký thì đưa ảnh, video chưa tải lên còn giữ trên máy về lại; báo khôi phục (xanh)
/// và lỗi lưu tạm (đỏ: hết chỗ, video quá lớn).
class NtCapturePendingNotices extends StatefulWidget {
  const NtCapturePendingNotices({
    super.key,
    required this.controller,
    required this.child,
  });

  final ContractorCaptureController controller;
  final Widget child;

  @override
  State<NtCapturePendingNotices> createState() =>
      _NtCapturePendingNoticesState();
}

class _NtCapturePendingNoticesState extends State<NtCapturePendingNotices> {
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
