import 'dart:async';

import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_camera_view.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_project_sheet.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_review.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_web_rules.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo_stamp.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Chụp nhật ký: vào máy ảnh ngay, chọn dự án sau (chưa có [projectId] / [site]); tải xong mở báo cáo, trả true.
class ContractorCapturePage extends StatefulWidget {
  const ContractorCapturePage({
    super.key,
    required this.repo,
    required this.location,
    this.projectId,
    this.site,
    this.controller,
    this.settings = const DeviceContractorSettingsStore(),
    this.gallery = const DeviceGallerySaver(),
    this.isWeb = kIsWeb,
    this.navBar,
    this.onExit,
    this.onAccount,
  });

  final ContractorRepository repo;
  final LocationService location;
  final int? projectId;
  final NtSite? site;
  final ContractorSettingsStore settings;
  final GallerySaver gallery;

  /// Web: mở máy ảnh xong mới hỏi vị trí; chỉ đóng máy ảnh khi trang ẩn ([ntShouldCloseCamera]).
  final bool isWeb;

  /// Dựng sẵn (dùng trong test); null thì trang tự tạo. Trang luôn giải phóng.
  final ContractorCaptureController? controller;

  /// Thanh tab dưới (nút giữa là nút chụp); bấm tab thì rời màn, trả về [AppShellExit].
  final AppShellBarBuilder? navBar;

  /// Có thì bấm tab gọi hàm này (app đóng cả trang dự án rồi chuyển tab) thay vì trả [AppShellExit].
  final void Function(BuildContext context, AppShellExit exit)? onExit;

  /// Nút Tài khoản trên thanh trên; null thì ẩn.
  final void Function(BuildContext context)? onAccount;

  @override
  State<ContractorCapturePage> createState() => _ContractorCapturePageState();
}

class _ContractorCapturePageState extends State<ContractorCapturePage>
    with WidgetsBindingObserver {
  late final ContractorCaptureController _controller =
      widget.controller ??
      ContractorCaptureController(
        repository: widget.repo,
        location: widget.location,
        settings: widget.settings,
        gallery: widget.gallery,
        projectId: widget.projectId,
        site: widget.site,
      );
  late final CaptureCamera _camera = CaptureCamera(
    onVideo: (file) =>
        unawaited(addNtCaptureVideo(_controller, file).then(_showError)),
    onError: _showError,
    maxVideo: captureVideoLimit(ContractorCaptureController.maxVideoBytes),
  );
  late final Listenable _changes = Listenable.merge([_controller, _camera]);
  final TextEditingController _note = TextEditingController();
  final FocusNode _noteAnchor = FocusNode(skipTraversal: true);
  bool _reviewing = false;
  int _stamping = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_controller.load());
    if (!widget.isWeb) unawaited(_controller.locate());
    final open = _camera.open();
    unawaited(widget.isWeb ? open.whenComplete(_controller.locate) : open);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera.dispose();
    _controller.dispose();
    _note.dispose();
    _noteAnchor.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (ntShouldCloseCamera(state, isWeb: widget.isWeb)) {
      unawaited(_camera.close());
    } else if (state == AppLifecycleState.resumed) {
      if (!_camera.ready) unawaited(_camera.open());
      // Vừa bật quyền vị trí trong Cài đặt máy: lấy lại GPS, không bắt bấm ô GPS.
      if (!_controller.hasPosition) unawaited(_controller.locate());
    }
  }

  void _showError(String message) {
    if (mounted && message.isNotEmpty) showAppSnackBar(context, message);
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
    setState(() => _stamping++);
    try {
      final bytes = await stampAppPhoto(
        await file.readAsBytes(),
        lines: ntStampLines(_controller, takenAt),
        code: newAppStampCode(),
        brand: _controller.stampBrand,
      );
      if (!mounted) return;
      final problem = _controller.addShot(
        'nhat-ky-${takenAt.millisecondsSinceEpoch}.jpg',
        bytes,
        takenAt,
      );
      if (problem.isNotEmpty) _showError(problem);
    } on Object {
      _showError('In giờ, vị trí lên ảnh không được, chụp lại nhé.');
    } finally {
      if (mounted) setState(() => _stamping--);
    }
  }

  Future<void> _onDone() async {
    if (_camera.recording) await _camera.stopRecording();
    if (mounted && _controller.hasMedia) setState(() => _reviewing = true);
  }

  /// false khi không tải được danh sách dự án (lỗi đã nằm ở controller.error).
  Future<bool> _onPick() async {
    final projects = await _controller.loadProjects();
    if (projects == null || !mounted) return false;
    final picked = await pickNtCaptureProject(
      context,
      repository: widget.repo,
      projects: projects,
    );
    if (picked != null && mounted) _controller.selectProject(picked);
    return mounted;
  }

  Future<void> _onUpload() async {
    if (_controller.needsProject && !await _onPick()) return;
    final result = await _controller.upload(_note.text);
    final projectId = _controller.projectId;
    if (!mounted) return;
    final notice = ntUploadNotice(_controller.saveError, result);
    if (notice.isNotEmpty) showAppSnackBar(context, notice);
    if (result == null || projectId == null) return;
    final logId = result.logId;
    if (logId == null) {
      Navigator.pop(context, true);
      return;
    }
    unawaited(
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.ntReport(projectId, logId),
        result: true,
        arguments: result.photos + result.videos,
      ),
    );
  }

  Future<void> _onLeave([AppShellExit? exit]) async {
    if (_controller.uploading) return;
    if (_reviewing) {
      setState(() => _reviewing = false);
      return;
    }
    final leave =
        !(_controller.hasMedia || _camera.recording) ||
        await confirmNtCaptureDiscard(context);
    if (!leave || !mounted) return;
    final go = widget.onExit;
    if (exit != null && go != null) return go(context, exit);
    Navigator.pop(context, exit);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) => PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_onLeave());
      },
      child: _reviewing
          ? NtCaptureReview(
              controller: _controller,
              note: _note,
              noteAnchor: _noteAnchor,
              onPick: widget.projectId == null && widget.site == null
                  ? () => unawaited(_onPick())
                  : null,
              onBack: () => setState(() => _reviewing = false),
              onUpload: () => unawaited(_onUpload()),
            )
          : NtCaptureCameraView(
              controller: _controller,
              camera: _camera,
              stamping: _stamping > 0 || _controller.brandLoading,
              onClose: () => unawaited(_onLeave()),
              onShoot: () => unawaited(_onShoot()),
              onDone: () => unawaited(_onDone()),
              onRetry: widget.isWeb ? () => unawaited(_camera.open()) : null,
              navBar: widget.navBar,
              closable: widget.onExit != null,
              onTab: (i) => unawaited(_onLeave(AppShellExit(i))),
              onAccount: switch (widget.onAccount) {
                final open? => () => open(context),
                null => null,
              },
            ),
    ),
  );
}
