import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Giữ khoảng của thanh trạng thái khi app bị che: bảng chia sẻ của Android (HyperOS...) ẩn thanh
/// trạng thái, trang bên dưới không còn nhảy lên rồi nhảy xuống.
class StableStatusBar extends StatefulWidget {
  const StableStatusBar({super.key, required this.child});

  /// Sau khi app hiện lại, chờ thanh trạng thái về chỗ cũ chừng này rồi mới thôi giữ.
  static const Duration settle = Duration(milliseconds: 600);

  final Widget child;

  @override
  State<StableStatusBar> createState() => _StableStatusBarState();
}

class _StableStatusBarState extends State<StableStatusBar>
    with WidgetsBindingObserver {
  double _top = 0;
  Orientation? _orientation;
  bool _holding = false;
  Timer? _release;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _release?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _release?.cancel();
    if (state == AppLifecycleState.resumed) {
      _release = Timer(StableStatusBar.settle, () {
        if (mounted) setState(() => _holding = false);
      });
    } else if (!_holding) {
      setState(() => _holding = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final top = media.viewPadding.top;
    if (!_holding) {
      _top = top;
      _orientation = media.orientation;
    }
    if (!_holding || top >= _top || media.orientation != _orientation) {
      return widget.child;
    }
    return MediaQuery(
      data: media.copyWith(
        viewPadding: media.viewPadding.copyWith(top: _top),
        padding: media.padding.copyWith(top: _top),
      ),
      child: widget.child,
    );
  }
}
