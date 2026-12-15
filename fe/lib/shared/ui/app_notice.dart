import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Loại câu báo sau một thao tác: thông tin, thành công, lỗi.
enum AppNoticeTone { info, success, error }

/// Câu báo đang hiện; [id] tăng mỗi lần báo để câu giống nhau vẫn hiện lại.
typedef AppNoticeEntry = ({String message, AppNoticeTone tone, int id});

/// Thời gian câu báo ở lại: câu lỗi hoặc câu dài ở lâu hơn để kịp đọc.
Duration appNoticeStay(String message, AppNoticeTone tone) =>
    tone == AppNoticeTone.error || message.length > 60
    ? const Duration(seconds: 5)
    : const Duration(seconds: 3);

/// Đặt trên Navigator (MaterialApp.builder): câu báo nổi ở phần trên màn, ngay dưới
/// thanh tiêu đề, trên mọi trang, hộp thoại, bảng trượt; không bị thanh tab, bàn phím che.
class AppNoticeHost extends StatefulWidget {
  const AppNoticeHost({super.key, required this.child});

  final Widget child;

  static AppNoticeHostState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<AppNoticeHostState>();

  @override
  State<AppNoticeHost> createState() => AppNoticeHostState();
}

class AppNoticeHostState extends State<AppNoticeHost> {
  AppNoticeEntry? _notice;
  int _count = 0;
  Timer? _timer;

  void show(String message, AppNoticeTone tone) {
    _timer?.cancel();
    setState(() => _notice = (message: message, tone: tone, id: ++_count));
    _timer = Timer(appNoticeStay(message, tone), _hide);
  }

  void _hide() {
    if (mounted) setState(() => _notice = null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notice = _notice;
    return Stack(
      children: [
        widget.child,
        _NoticeSlot(
          child: AnimatedSwitcher(
            duration: AppMotion.fast,
            child: notice == null
                ? const SizedBox.shrink()
                : AppNoticeBanner(
                    key: ValueKey(notice.id),
                    message: notice.message,
                    tone: notice.tone,
                  ),
          ),
        ),
      ],
    );
  }
}

/// Không có [AppNoticeHost] (trang lẻ trong test): hiện câu báo ở lớp phủ gốc, tự tắt.
void showAppNoticeOverlay(
  BuildContext context,
  String message,
  AppNoticeTone tone,
) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _OverlayNotice(
      message: message,
      tone: tone,
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _OverlayNotice extends StatefulWidget {
  const _OverlayNotice({
    required this.message,
    required this.tone,
    required this.onDone,
  });

  final String message;
  final AppNoticeTone tone;
  final VoidCallback onDone;

  @override
  State<_OverlayNotice> createState() => _OverlayNoticeState();
}

class _OverlayNoticeState extends State<_OverlayNotice> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(appNoticeStay(widget.message, widget.tone), widget.onDone);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _NoticeSlot(
    child: AppNoticeBanner(message: widget.message, tone: widget.tone),
  );
}

/// Chỗ đặt câu báo: dưới thanh trạng thái và thanh tiêu đề (nút quay lại vẫn thấy),
/// không nhận chạm để không chặn thao tác bên dưới.
class _NoticeSlot extends StatelessWidget {
  const _NoticeSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    top: 0,
    left: 0,
    right: 0,
    child: IgnorePointer(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: AppSize.header),
          child: child,
        ),
      ),
    ),
  );
}

/// Dải báo nổi, màu theo [tone].
class AppNoticeBanner extends StatelessWidget {
  const AppNoticeBanner({super.key, required this.message, required this.tone});

  static const double _maxWidth = 480;

  final String message;
  final AppNoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (
      Color background,
      Color foreground,
      Color line,
      IconData icon,
    ) = switch (tone) {
      AppNoticeTone.info => (c.brand, c.onBrand, c.onBrand, AppIcons.info),
      AppNoticeTone.success => (
        c.successTint,
        c.text,
        c.success,
        AppIcons.check,
      ),
      AppNoticeTone.error => (c.dangerTint, c.text, c.danger, AppIcons.warning),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Semantics(
            liveRegion: true,
            container: true,
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpace.s3),
                decoration: BoxDecoration(
                  color: background,
                  border: Border.all(color: line),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  boxShadow: const [AppShadow.lg],
                ),
                child: Row(
                  spacing: AppSpace.s2,
                  children: [
                    Icon(icon, size: AppSize.icon, color: line),
                    Expanded(
                      child: Text(
                        message,
                        style: TextStyle(
                          fontSize: AppFont.md,
                          fontWeight: AppFont.medium,
                          color: foreground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
