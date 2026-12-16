import 'dart:async';

import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_camera_host.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_camera_view.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_pending_notices.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_project_sheet.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_review.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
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
    this.pending = const NoPendingMediaStore(),
    this.isWeb = kIsWeb,
    this.navBar,
    this.onExit,
    this.onAccount,
    this.ensureSignedIn,
  });

  final ContractorRepository repo;
  final LocationService location;
  final int? projectId;
  final NtSite? site;
  final ContractorSettingsStore settings;
  final GallerySaver gallery;

  /// Ảnh, video chưa tải lên giữ trên máy (tải lại trang, app bị đóng vẫn còn).
  final PendingMediaStore pending;

  /// Web: mở máy ảnh xong mới hỏi vị trí; chỉ đóng máy ảnh khi trang ẩn ([ntShouldCloseCamera]).
  final bool isWeb;

  /// Dựng sẵn (dùng trong test); null thì trang tự tạo. Trang luôn giải phóng.
  final ContractorCaptureController? controller;

  /// Thanh tab dưới (nút giữa là nút chụp); bấm tab thì rời màn, trả về [AppShellExit].
  final AppShellBarBuilder? navBar;

  /// Có thì bấm tab gọi hàm này (app đóng cả trang dự án rồi chuyển tab) thay vì trả [AppShellExit].
  final void Function(BuildContext context, AppShellExit exit)? onExit;

  /// Nút Tài khoản trên thanh trên; null thì ẩn. Đóng trang thì nạp lại tên, logo, lưới.
  final FutureOr<void> Function(BuildContext context)? onAccount;

  /// Hết phiên lúc còn ảnh chưa gửi: mời đăng nhập lại; false thì dừng, giữ nguyên ảnh.
  final Future<bool> Function(BuildContext context)? ensureSignedIn;

  @override
  State<ContractorCapturePage> createState() => _ContractorCapturePageState();
}

class _ContractorCapturePageState extends State<ContractorCapturePage>
    with WidgetsBindingObserver, NtCaptureCameraHost {
  late final ContractorCaptureController _controller =
      widget.controller ??
      ContractorCaptureController(
        repository: widget.repo,
        location: widget.location,
        settings: widget.settings,
        gallery: widget.gallery,
        projectId: widget.projectId,
        site: widget.site,
        pendingStore: widget.pending,
      );
  late final CaptureCamera _camera = CaptureCamera(
    onVideo: (file) => unawaited(onVideo(file)),
    onError: showProblem,
    maxVideo: captureVideoLimit(ContractorCaptureController.maxVideoBytes),
  );
  late final Listenable _changes = Listenable.merge([_controller, _camera]);
  final TextEditingController _note = TextEditingController();
  final FocusNode _noteAnchor = FocusNode(skipTraversal: true);
  bool _reviewing = false;
  bool _sending = false;
  bool _picking = false;

  @override
  ContractorCaptureController get capture => _controller;
  @override
  CaptureCamera get camera => _camera;
  @override
  bool get isWeb => widget.isWeb;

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

  Future<void> _onDone() async {
    if (_camera.recording) await _camera.stopRecording();
    if (mounted && _controller.hasMedia) setState(() => _reviewing = true);
  }

  /// false khi không tải được danh sách dự án (lỗi đã nằm ở controller.error).
  Future<bool> _onPick() async {
    if (_picking) return false;
    _picking = true;
    try {
      return await _pickProject();
    } finally {
      _picking = false;
    }
  }

  Future<bool> _pickProject() async {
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

  Future<void> _onAccount() async {
    await widget.onAccount?.call(context);
    if (mounted) await _controller.load();
  }

  Future<void> _onUpload() async {
    if (_sending || _picking) return;
    _sending = true;
    try {
      final signIn = widget.ensureSignedIn;
      if (signIn != null && !await signIn(context)) return;
      if (mounted) await _send();
    } finally {
      _sending = false;
    }
  }

  Future<void> _send() async {
    if (_controller.needsProject && !await _onPick()) return;
    final result = await _controller.upload(_note.text);
    final projectId = _controller.projectId;
    if (!mounted) return;
    final (:text, :failed) = ntUploadNotice(_controller.saveError, result);
    if (text.isNotEmpty) {
      failed ? showAppError(context, text) : showAppSuccess(context, text);
    }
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
    if (_reviewing) return setState(() => _reviewing = false);
    final leave =
        !(_controller.hasMedia || _camera.recording) ||
        await confirmNtCaptureDiscard(context);
    if (leave && _controller.hasMedia) await _controller.discardPending();
    if (!leave || !mounted) return;
    final go = widget.onExit;
    if (exit != null && go != null) return go(context, exit);
    Navigator.pop(context, exit);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) => NtCapturePendingNotices(
      controller: _controller,
      child: PopScope<Object?>(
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
                stamping: stamping || _controller.brandLoading,
                onClose: () => unawaited(_onLeave()),
                onShoot: () => unawaited(onShoot()),
                onDone: () => unawaited(_onDone()),
                // Như màn CTV: web mở lại từ cú chạm; máy thật khi lỗi có thể hết (máy ảnh bận).
                onRetry: widget.isWeb || _camera.canRetry
                    ? () => unawaited(_camera.open())
                    : null,
                navBar: widget.navBar,
                closable: widget.onExit != null,
                onTab: (i) => unawaited(_onLeave(AppShellExit(i))),
                onAccount: widget.onAccount == null
                    ? null
                    : () => unawaited(_onAccount()),
              ),
      ),
    ),
  );
}
