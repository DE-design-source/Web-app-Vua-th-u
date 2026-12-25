import 'dart:async';

import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/capture_options.dart';
import 'package:buildmap/features/dossier/photo_similarity.dart';
import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/features/dossier/widgets/capture_layout.dart';
import 'package:buildmap/features/dossier/widgets/capture_rejects_dialog.dart';
import 'package:buildmap/features/dossier/widgets/capture_stamp.dart';
import 'package:buildmap/features/dossier/widgets/capture_top_bar.dart';
import 'package:buildmap/features/dossier/widgets/capture_web_rules.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_photo_stamp.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Chụp ảnh, quay video công trình bằng máy ảnh trong app (không chọn ảnh có sẵn, 22/12/2026); trả về mã hồ sơ sau khi tải lên.
class CapturePage extends StatefulWidget {
  const CapturePage({
    super.key,
    required this.controller,
    this.ensureSignedIn,
    this.options,
    this.onAccount,
    this.navBar,
    this.onQueued,
    this.isWeb = kIsWeb,
    this.listCameras = availableCameras,
  });

  final CaptureController controller;

  /// Web: mở máy ảnh rồi mới hỏi vị trí; lỗi thì mời bấm "Mở máy ảnh".
  final bool isWeb;
  final Future<List<CameraDescription>> Function() listCameras;

  /// Khách: đăng nhập trước khi gửi; false thì dừng, ảnh vẫn giữ.
  final Future<bool> Function(BuildContext context)? ensureSignedIn;

  /// Lưới căn khung, lưu ảnh vào máy; null thì không có lưới, không lưu.
  final CaptureOptions? options;

  /// Nút Tài khoản trên thanh trên; đóng trang mở ra thì đọc lại cài đặt.
  final Future<void> Function(BuildContext context)? onAccount;

  /// Thanh tab dưới (nút giữa là nút chụp); bấm tab thì rời màn, trả về [AppShellExit].
  final AppShellBarBuilder? navBar;

  /// Có thì bấm Xong lúc mất mạng sẽ chuyển ảnh sang hàng chờ tự gửi, đóng màn, rồi gọi hàm này.
  final VoidCallback? onQueued;

  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage> with WidgetsBindingObserver {
  late final CaptureCamera _camera = CaptureCamera(
    onVideo: (file) =>
        unawaited(addCaptureVideo(widget.controller, file).then(_showError)),
    onError: _showError,
    listCameras: widget.listCameras,
    maxVideo: captureVideoLimit(CaptureController.maxVideoBytes),
  );
  bool _shooting = false;
  late final Listenable _changes = Listenable.merge([
    widget.controller,
    _camera,
    widget.options,
  ]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.options?.load());
    if (widget.isWeb) {
      // Safari: hai hộp hỏi quyền cùng lúc thì hộp máy ảnh hay bị từ chối.
      unawaited(_camera.open().whenComplete(widget.controller.locate));
    } else {
      unawaited(widget.controller.locate());
      unawaited(_camera.open());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera.dispose();
    widget.controller.dispose();
    widget.options?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (shouldCloseCamera(state)) {
      unawaited(_camera.close());
    } else if (state == AppLifecycleState.resumed) {
      if (!_camera.ready) unawaited(_camera.open());
      unawaited(widget.controller.onResumed());
    }
  }

  void _showError(String message) {
    if (mounted && message.isNotEmpty) showAppError(context, message);
  }

  Future<void> _onShoot() async {
    if (_camera.mode == CaptureMode.video) {
      await (_camera.recording
          ? _camera.stopRecording()
          : _camera.startRecording());
      return;
    }
    if (_shooting || widget.controller.busy) return;
    _shooting = true;
    final controller = widget.controller;
    await controller.ensureFresh();
    final at = controller.place;
    final shot = mounted && at.position != null
        ? await _camera.takePicture()
        : null;
    _shooting = false;
    if (at.position == null) _showError(CaptureTopBar.noGpsMessage);
    if (shot == null || !mounted) return;
    final (file, takenAt) = shot;
    try {
      final source = await file.readAsBytes();
      final fingerprint = await photoFingerprintOf(source);
      if (!mounted) return;
      final similar = controller.similarProblem(fingerprint);
      if (similar.isNotEmpty) {
        _showError(similar);
        return;
      }
      final bytes = await stampAppPhoto(
        source,
        lines: captureStampLines(controller, takenAt, at: at),
        code: newAppStampCode(),
      );
      final problem = controller.addShot(
        'camera_${takenAt.millisecondsSinceEpoch}.jpg',
        bytes,
        takenAt,
        fingerprint: fingerprint,
        at: at,
      );
      _showError(problem);
      if (problem.isEmpty) {
        unawaited(widget.options?.save(bytes, takenAt).then(_showError));
      }
    } on Object {
      // Đọc, in chữ lên ảnh lỗi (kể cả Error trên web): báo, không im lặng.
      _showError('Chưa chụp được, thử lại nhé.');
    }
  }

  Future<void> _onAccount(Future<void> Function(BuildContext) open) async {
    await open(context);
    if (mounted) await widget.options?.load();
  }

  Future<void> _onDone() async {
    final controller = widget.controller;
    final ensureSignedIn = widget.ensureSignedIn;
    final ok = await controller.submit(switch (ensureSignedIn) {
      null => null,
      final signIn => () async {
        if (!await signIn(context) || !mounted) return false;
        await controller.refreshAddress();
        return mounted;
      },
    });
    if (!ok) {
      if (mounted) await _queue();
      return;
    }
    if (!mounted) return;
    showAppSuccess(context, 'Đã tải lên hồ sơ.');
    await showCaptureRejects(context, controller.messages);
    if (mounted) Navigator.pop(context, controller.dossierId);
  }

  /// Mất mạng khi bấm Xong: giữ ảnh ở hàng chờ tự gửi, đóng màn để chụp hồ sơ khác.
  Future<void> _queue() async {
    final controller = widget.controller;
    final queued = widget.onQueued;
    if (queued == null || !controller.offline) return;
    if (!await controller.keepForLater() || !mounted) return;
    showAppSuccess(context, 'Đã lưu trên máy, có mạng sẽ tự gửi.');
    queued();
    await showCaptureRejects(context, controller.messages);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _onLeave([AppShellExit? exit]) async {
    final controller = widget.controller;
    if (controller.busy) return;
    final pending = [
      if (controller.hasMedia) controller.mediaLabel,
      if (_camera.recording) 'video đang quay',
    ];
    final leave =
        pending.isEmpty ||
        await showAppConfirmDialog(
          context,
          title: 'Bỏ ${pending.join(' và ')} chưa tải?',
          message: 'Ảnh, video chưa tải lên sẽ mất.',
          confirmLabel: 'Bỏ và thoát',
        );
    if (leave && controller.hasMedia) await controller.discardPending();
    if (!leave || !mounted) return;
    // Tải dở rồi thoát: lý do ảnh bị loại ở các lô đã gửi vẫn phải được xem.
    await showCaptureRejects(context, controller.messages);
    if (mounted) Navigator.pop(context, exit ?? controller.dossierId);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) {
      final controller = widget.controller;
      return PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_onLeave());
        },
        child: CaptureLayout(
          controller: controller,
          camera: _camera,
          // Gọi open() ngay trong lần bấm để Safari coi là người dùng yêu cầu.
          onRetry: () => unawaited(_camera.open()),
          onClose: () => unawaited(_onLeave()),
          navBar: widget.navBar,
          onTab: (i) => unawaited(_onLeave(AppShellExit(i))),
          onAccount: switch (widget.onAccount) {
            final open? => () => unawaited(_onAccount(open)),
            null => null,
          },
          grid: widget.options?.grid ?? false,
          onShoot: () => unawaited(_onShoot()),
          onDone: () => unawaited(_onDone()),
        ),
      );
    },
  );
}
