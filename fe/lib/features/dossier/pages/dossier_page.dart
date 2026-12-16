import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/widgets/dossier_actions.dart';
import 'package:buildmap/features/dossier/widgets/dossier_detail_body.dart';
import 'package:buildmap/features/dossier/widgets/dossier_form.dart';
import 'package:buildmap/features/dossier/widgets/dossier_share.dart';
import 'package:buildmap/features/dossier/widgets/dossier_submitted_dialog.dart';
import 'package:buildmap/features/dossier/widgets/dossier_update_message.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class DossierPage extends StatefulWidget {
  const DossierPage({
    super.key,
    required this.controller,
    required this.config,
    this.extra,
  });

  final DossierDetailController controller;
  final AppConfigModel config;

  final Widget? extra;

  @override
  State<DossierPage> createState() => _DossierPageState();
}

class _DossierPageState extends State<DossierPage> {
  static const int _maxVideoBytes = 100 * 1024 * 1024;

  DossierFormState? _form;

  DossierDetailController get _controller => widget.controller;

  bool get _dirty {
    final detail = _controller.detail;
    final form = _form;
    return detail != null &&
        form != null &&
        detail.editable &&
        form.fields != detail.fields;
  }

  @override
  void initState() {
    super.initState();
    _controller.onAiDone = _onAiDone;
    unawaited(_load());
  }

  void _onAiDone(DossierDetailModel before, DossierDetailModel after) =>
      _form?.refill(before.fields, after.fields);

  @override
  void dispose() {
    _form?.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _controller.load();
    final detail = _controller.detail;
    if (!mounted || detail == null || _form != null) return;
    setState(() => _form = DossierFormState(detail.fields));
  }

  Future<void> _onSave() async {
    final form = _form;
    if (form == null) return;
    FocusScope.of(context).unfocus();
    _report(await _saved(() => _controller.save(form.fields)), 'Đã lưu nháp.');
  }

  Future<void> _onSubmit() async {
    final form = _form;
    if (form == null) return;
    FocusScope.of(context).unfocus();
    final ok = await _saved(() => _controller.submit(form.fields));
    if (!mounted) return;
    if (ok) {
      await showDossierSubmitted(
        context,
        _controller.detail?.dossier.code ?? '',
      );
      if (mounted) _report(ok, '');
    } else if (_controller.busy.isEmpty) {
      form.reveal(_controller.fieldErrors);
      _report(false, '');
    }
  }

  /// Máy chủ chuẩn hoá thông tin khi lưu (SĐT, số tầng): đưa ô nhập về bản đó
  /// để quay lại không hỏi "Thoát khi chưa lưu?" dù đã lưu hết.
  Future<bool> _saved(Future<bool> Function() action) async {
    final before = _controller.detail;
    final ok = await action();
    final after = _controller.detail;
    if (mounted && after != null && !identical(after, before)) {
      _form?.reset(after.fields);
    }
    return ok;
  }

  Future<void> _onAddPhotos() async {
    final form = _form;
    if (form != null &&
        _dirty &&
        !await _saved(() => _controller.save(form.fields))) {
      return _report(false, '');
    }
    if (!mounted) return;
    await Navigator.pushNamed(context, AppRoutes.captureFor(_controller.id));
    await _controller.load();
  }

  Future<void> _onAddVideo(ImageSource source) async {
    try {
      final file = await ImagePicker().pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 3),
      );
      if (file == null || !mounted) return;
      if (await file.length() > _maxVideoBytes) {
        if (mounted) showAppError(context, 'Video tối đa 100 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      final upload = UploadFile(name: file.name, bytes: bytes);
      _report(await _controller.addVideo(upload), 'Đã tải video lên.');
    } on Exception {
      if (mounted) showAppError(context, 'Không mở được video.');
    }
  }

  Future<void> _onPlay(DossierVideoModel video) async {
    final opened = await launchUrl(
      _controller.videoUri(video.url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) showAppError(context, 'Không mở được video.');
  }

  Future<void> _onShareZalo() async {
    final detail = _controller.detail;
    if (detail == null) return;
    final text = dossierUpdateMessage(detail, widget.config.stages);
    await shareDossierToZalo(context, text);
  }

  /// Báo kết quả một thao tác: [done] khi xong, câu lỗi của máy chủ khi hỏng.
  void _report(bool ok, String done) {
    if (!mounted) return;
    final error = _controller.error;
    final notice = _controller.notice;
    if (ok && notice.isNotEmpty) return showAppSnackBar(context, notice);
    if (ok && done.isNotEmpty) return showAppSuccess(context, done);
    if (ok) return;
    if (error.isEmpty && _controller.busy.isNotEmpty) return;
    showAppError(context, error.isEmpty ? 'Chưa làm được, thử lại.' : error);
  }

  Future<void> _onLeave() async {
    if (_controller.busy.isNotEmpty) return;
    final leave = await showAppConfirmDialog(
      context,
      title: 'Thoát khi chưa lưu?',
      message: 'Thông tin vừa nhập sẽ mất.',
      confirmLabel: 'Thoát',
    );
    if (leave && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_dirty || _controller.busy.isNotEmpty) {
          unawaited(_onLeave());
        } else {
          Navigator.pop(context);
        }
      },
      child: AppPage(
        title: 'Chi tiết hồ sơ',
        subtitle: _controller.detail?.dossier.code,
        body: _body(),
        bottom: _actions(),
      ),
    ),
  );

  Widget _body() {
    final detail = _controller.detail;
    final form = _form;
    if (detail == null && _controller.notFound) {
      return AppEmptyState(
        title: 'Không tìm thấy hồ sơ',
        message: 'Hồ sơ đã bị xoá hoặc không thuộc tài khoản của bạn.',
        actionLabel: 'Quay lại',
        onAction: () => Navigator.pop(context),
      );
    }
    if (detail == null || form == null) {
      return _controller.loadError.isNotEmpty
          ? AppEmptyState.error(_controller.loadError, onRetry: _load)
          : const AppLoading();
    }
    return RefreshIndicator(
      onRefresh: _controller.load,
      child: DossierDetailBody(
        controller: _controller,
        detail: detail,
        form: form,
        config: widget.config,
        onAddPhotos: _onAddPhotos,
        onRecordVideo: () => _onAddVideo(ImageSource.camera),
        onPickVideo: () => _onAddVideo(ImageSource.gallery),
        onPlay: _onPlay,
        onShare: _onShareZalo,
        extra: widget.extra,
      ),
    );
  }

  Widget? _actions() {
    final detail = _controller.detail;
    if (detail == null || !detail.editable) return null;
    return DossierActions(
      missing: detail.checklist.where((item) => !item.ok).length,
      error: _controller.error,
      busy: _controller.busy,
      onSave: _onSave,
      onSubmit: _onSubmit,
    );
  }
}
