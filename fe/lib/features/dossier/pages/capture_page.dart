import 'dart:async';

import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/capture_options.dart';
import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/features/dossier/pages/customer_report_page.dart';
import 'package:buildmap/features/dossier/widgets/capture_layout.dart';
import 'package:buildmap/features/dossier/widgets/capture_photo.dart';
import 'package:buildmap/features/dossier/widgets/capture_review.dart';
import 'package:buildmap/features/dossier/widgets/capture_web_rules.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Chụp ảnh, quay video hoặc chọn ảnh công trình; trả về mã hồ sơ sau khi tải lên.
class CapturePage extends StatefulWidget {
  const CapturePage({
    super.key,
    required this.controller,
    this.picker,
    this.ensureSignedIn,
    this.options,
    this.onAccount,
    this.navBar,
    this.isWeb = kIsWeb,
    this.listCameras = availableCameras,
  });

  final CaptureController controller;
  final ImagePicker? picker;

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

  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage> with WidgetsBindingObserver {
  late final ImagePicker _picker = widget.picker ?? ImagePicker();
  late final CaptureCamera _camera = CaptureCamera(
    onVideo: (file) =>
        unawaited(addCaptureVideo(widget.controller, file).then(_showError)),
    onError: _showError,
    listCameras: widget.listCameras,
  );
  late final Listenable _changes = Listenable.merge([
    widget.controller,
    widget.controller.checks,
    _camera,
    widget.options,
  ]);

  /// Màn xác nhận (sau khi bấm Xong) đang mở.
  bool _review = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.options?.load());
    unawaited(widget.controller.loadExisting());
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
    } else if (state == AppLifecycleState.resumed && !_camera.ready) {
      unawaited(_camera.open());
    }
  }

  void _showError(String message) {
    if (mounted && message.isNotEmpty) showAppSnackBar(context, message);
  }

  Future<void> _onPick() async =>
      _showError(await pickCapturePhotos(_picker, widget.controller));

  Future<void> _onShoot() async {
    if (_camera.mode == CaptureMode.video) {
      await (_camera.recording
          ? _camera.stopRecording()
          : _camera.startRecording());
      return;
    }
    final shot = await _camera.takePicture();
    if (shot == null || !mounted) return;
    final (file, takenAt) = shot;
    _showError(
      await addCapturePhoto(
        widget.controller,
        file,
        takenAt,
        options: widget.options,
        onError: _showError,
      ),
    );
  }

  Future<void> _onAccount(Future<void> Function(BuildContext) open) async {
    await open(context);
    if (mounted) await widget.options?.load();
  }

  void _onDone() => setState(() => _review = true);

  void _onBack() {
    if (!widget.controller.uploading) setState(() => _review = false);
  }

  /// Tải lên; có ảnh lên hồ sơ thì bước cuối là báo cáo gửi chủ nhà (bỏ qua được).
  Future<void> _onUpload() async {
    final controller = widget.controller;
    final ensureSignedIn = widget.ensureSignedIn;
    if (ensureSignedIn != null) {
      if (controller.uploading || !controller.hasMedia) return;
      if (!await ensureSignedIn(context) || !mounted) return;
      await controller.refreshAddress();
      if (!mounted) return;
    }
    final ok = await controller.upload();
    if (!ok || !mounted) return;
    final messages = controller.messages;
    if (messages.isNotEmpty) showAppSnackBar(context, messages.join('\n'));
    final id = controller.dossierId;
    if (controller.photosSent && id != null) {
      final repository = controller.repository;
      await Navigator.push(
        context,
        CustomerReportPage.route(
          dossierId: id,
          load: () => repository.detail(id),
          photo: (photo) => AppPhotoSource(
            repository.photoUrl(photo, card: true),
            repository.photoHeaders,
          ),
          uploaded: true,
        ),
      );
      if (!mounted) return;
    }
    Navigator.pop(context, id);
  }

  Future<void> _onLeave([AppShellExit? exit]) async {
    final controller = widget.controller;
    if (controller.uploading) return;
    final pending = [
      if (controller.shots.isNotEmpty) '${controller.shots.length} ảnh',
      if (controller.videos.isNotEmpty) '${controller.videos.length} video',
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
    if (leave && mounted) Navigator.pop(context, exit ?? controller.dossierId);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) {
      final controller = widget.controller;
      final pick = controller.uploading || controller.full ? null : _onPick;
      return PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          _review && controller.hasMedia ? _onBack() : unawaited(_onLeave());
        },
        child: _review && controller.hasMedia
            ? CaptureReview(
                controller: controller,
                onBack: _onBack,
                onUpload: () => unawaited(_onUpload()),
              )
            : CaptureLayout(
                controller: controller,
                camera: _camera,
                onPick: pick,
                // Gọi open() ngay trong lần bấm để Safari coi là người dùng yêu cầu.
                onRetry: widget.isWeb ? () => unawaited(_camera.open()) : null,
                onClose: () => unawaited(_onLeave()),
                navBar: widget.navBar,
                onTab: (i) => unawaited(_onLeave(AppShellExit(i))),
                onAccount: switch (widget.onAccount) {
                  final open? => () => unawaited(_onAccount(open)),
                  null => null,
                },
                grid: widget.options?.grid ?? false,
                onShoot: () => unawaited(_onShoot()),
                onDone: _onDone,
              ),
      );
    },
  );
}
