import 'dart:async';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Công tắc "Định vị": bật khi máy đang bật định vị và đã cho app dùng vị trí.
/// Bấm bật: app hỏi quyền; máy chặn hẳn hoặc tắt định vị thì mở Cài đặt (web: báo cách mở).
/// Bấm tắt: app không tự thu hồi quyền được, mở Cài đặt để người dùng tắt.
/// Quay lại từ Cài đặt thì xem lại.
class AccountLocationTile extends StatefulWidget {
  const AccountLocationTile({
    super.key,
    required this.location,
    required this.isWeb,
  });

  final LocationService location;
  final bool isWeb;

  @override
  State<AccountLocationTile> createState() => _AccountLocationTileState();
}

class _AccountLocationTileState extends State<AccountLocationTile>
    with WidgetsBindingObserver {
  LocationProblem? _problem;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_load());
  }

  Future<void> _load() async {
    final p = await widget.location.status();
    if (!mounted) return;
    setState(() {
      _problem = p;
      _loading = false;
    });
  }

  Future<void> _onChanged(bool on) async {
    setState(() => _busy = true);
    try {
      if (!on) {
        if (!widget.isWeb) await widget.location.openSettings();
        return;
      }
      final r = await widget.location.current();
      if (!mounted) return;
      final p = r.problem;
      if (p == LocationProblem.deniedForever || p == LocationProblem.off) {
        if (widget.isWeb) {
          showAppError(context, locationWebSettingsHint);
        } else {
          await widget.location.openSettings();
        }
      } else if (p != null) {
        showAppError(context, r.message);
      }
    } finally {
      await _load();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final on = !_loading && _problem == null;
    final onChanged = _loading || _busy
        ? null
        : (bool v) => unawaited(_onChanged(v));
    return MergeSemantics(
      child: AppListTile(
        large: true,
        leading: on ? AppIcons.location : AppIcons.locationOff,
        leadingTone: on ? AppTone.success : AppTone.danger,
        title: 'Định vị',
        subtitle: _loading
            ? null
            : on
            ? 'Đã bật'
            : LocationResult.failed(_problem!).message,
        onTap: onChanged == null ? null : () => onChanged(!on),
        trailing: Switch(
          value: on,
          onChanged: onChanged,
          activeTrackColor: c.success,
          activeThumbColor: c.onPrimary,
          inactiveTrackColor: c.borderStrong,
          inactiveThumbColor: c.surface,
          trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          thumbIcon: const WidgetStatePropertyAll(Icon(null)),
        ),
      ),
    );
  }
}
