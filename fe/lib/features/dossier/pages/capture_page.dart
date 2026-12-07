import 'dart:async';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/capture_options.dart';
import 'package:buildmap/features/dossier/photo_similarity.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/features/dossier/widgets/capture_layout.dart';
import 'package:buildmap/features/dossier/widgets/capture_stamp.dart';
import 'package:buildmap/features/dossier/widgets/capture_web_rules.dart';
import 'package:buildmap/shared/ui/app_photo_stamp.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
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
    this.isWeb = kIsWeb,
    this.listCameras = availableCameras,
  });

  final CaptureController controller;
  final ImagePicker? picker;

  /// Bản web: mở máy ảnh trước rồi mới hỏi vị trí; lỗi thì mời bấm "Mở máy ảnh".
  final bool isWeb;
  final Future<List<CameraDescription>> Function() listCameras;

  /// Khách: đăng nhập trước khi gửi; false thì dừng, ảnh vẫn giữ.
  final Future<bool> Function(BuildContext context)? ensureSignedIn;

  /// Lưới căn khung, lưu ảnh vào máy; null thì không có lưới, không lưu.
  final CaptureOptions? options;

  /// Nút Tài khoản trên thanh trên; đóng trang mở ra thì đọc lại cài đặt.
  final Future<void> Function(BuildContext context)? onAccount;

  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage> with WidgetsBindingObserver {
  late final ImagePicker _picker = widget.picker ?? ImagePicker();
  late final CaptureCamera _camera = CaptureCamera(
    onVideo: (file) => unawaited(_saveVideo(file)),
    onError: _showError,
    listCameras: widget.listCameras,
  );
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
    } else if (state == AppLifecycleState.resumed && !_camera.ready) {
      unawaited(_camera.open());
    }
  }

  void _showError(String message) {
    if (mounted && message.isNotEmpty) showAppSnackBar(context, message);
  }

  Future<void> _onPick() async {
    final controller = widget.controller;
    final room = controller.maxPhotos - controller.shots.length;
    if (room <= 0) return;
    try {
      final files = await _picker.pickMultiImage(
        limit: room > 1 ? room : null,
        requestFullMetadata: true,
      );
      final shots = [
        for (final f in files.take(room))
          ShotModel(name: f.name, bytes: await f.readAsBytes()),
      ];
      if (mounted) controller.addPicked(shots);
    } on Exception {
      _showError('Không mở được ảnh. Kiểm tra quyền truy cập.');
    }
  }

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
    try {
      final source = await file.readAsBytes();
      final fingerprint = await photoFingerprintOf(source);
      if (!mounted) return;
      final similar = widget.controller.similarProblem(fingerprint);
      if (similar.isNotEmpty) {
        _showError(similar);
        return;
      }
      final bytes = await stampAppPhoto(
        source,
        lines: captureStampLines(widget.controller, takenAt),
        code: newAppStampCode(),
      );
      final problem = widget.controller.addShot(
        'camera_${takenAt.millisecondsSinceEpoch}.png',
        bytes,
        takenAt,
        fingerprint: fingerprint,
      );
      _showError(problem);
      if (problem.isEmpty) {
        unawaited(widget.options?.save(bytes, takenAt).then(_showError));
      }
    } on Exception {
      _showError('Chưa chụp được, thử lại nhé.');
    }
  }

  Future<void> _onAccount(Future<void> Function(BuildContext) open) async {
    await open(context);
    if (mounted) await widget.options?.load();
  }

  Future<void> _saveVideo(XFile file) async {
    try {
      if (await file.length() > CaptureController.maxVideoBytes) {
        _showError('Video tối đa 100 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      final name = captureVideoName(
        file.name,
        file.mimeType,
        DateTime.now().millisecondsSinceEpoch,
      );
      final problem = widget.controller.addVideo(
        UploadFile(name: name, bytes: bytes),
      );
      if (problem.isNotEmpty) _showError(problem);
    } on Exception {
      _showError('Không đọc được video vừa quay.');
    }
  }

  Future<void> _onDone() async {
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
    final messages = widget.controller.messages;
    if (messages.isNotEmpty) showAppSnackBar(context, messages.join('\n'));
    Navigator.pop(context, widget.controller.dossierId);
  }

  Future<void> _onLeave() async {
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
    if (leave && mounted) Navigator.pop(context, controller.dossierId);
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
          if (!didPop) unawaited(_onLeave());
        },
        child: CaptureLayout(
          controller: controller,
          camera: _camera,
          onPick: pick,
          // Gọi open() ngay trong lần bấm để Safari coi là người dùng yêu cầu.
          onRetry: widget.isWeb ? () => unawaited(_camera.open()) : null,
          onClose: () => unawaited(_onLeave()),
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
