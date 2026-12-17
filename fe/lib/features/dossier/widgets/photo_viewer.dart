import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/shared/layout/app_viewer_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Mở màn xem ảnh lớn của hồ sơ, bắt đầu từ ảnh [index].
Future<void> showPhotoViewer(
  BuildContext context, {
  required DossierDetailController controller,
  required DossierDetailModel detail,
  required int index,
}) => showAppViewer(
  context,
  (_) => PhotoViewer(
    controller: controller,
    photos: detail.photos,
    editable: controller.mediaEditable,
    initial: index,
  ),
);

/// Hỏi lại rồi xoá ảnh; true khi đã đồng ý xoá.
Future<bool> confirmDeletePhoto(BuildContext context, int number) =>
    showAppConfirmDialog(
      context,
      title: 'Xoá ảnh $number?',
      message: 'Ảnh sẽ bị xoá khỏi hồ sơ.',
      confirmLabel: 'Xoá ảnh',
    );

/// Báo kết quả xoá ảnh, video của hồ sơ: [done] khi xong, câu lỗi của máy chủ khi hỏng.
void reportDossierDelete(
  BuildContext context,
  DossierDetailController controller, {
  required bool ok,
  required String done,
}) {
  if (!context.mounted) return;
  if (ok && controller.notice.isNotEmpty) {
    return showAppSnackBar(context, controller.notice);
  }
  if (ok) return showAppSuccess(context, done);
  if (controller.error.isNotEmpty) showAppError(context, controller.error);
}

/// Xem lớn từng ảnh, vuốt ngang để chuyển; giờ chụp, địa chỉ, lý do lỗi.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({
    super.key,
    required this.controller,
    required this.photos,
    required this.editable,
    required this.initial,
  });

  final DossierDetailController controller;
  final List<DossierPhotoModel> photos;
  final bool editable;
  final int initial;

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final PageController _pages = PageController(
    initialPage: widget.initial,
  );
  late int _index = widget.initial;
  bool _zoomed =
      false; // đang phóng ảnh: khoá vuốt sang ảnh khác để kéo xem chỗ khác

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _onDelete() async {
    final photo = widget.photos[_index];
    final ok = await confirmDeletePhoto(context, _index + 1);
    if (!ok || !mounted) return;
    // Màn xem ảnh đóng ngay: báo kết quả qua Navigator còn sống.
    final navigator = Navigator.of(context)..pop();
    final controller = widget.controller;
    final number = _index + 1;
    final deleted = await controller.deletePhoto(photo.id);
    if (!navigator.mounted) return;
    reportDossierDelete(
      navigator.context,
      controller,
      ok: deleted,
      done: 'Đã xoá ảnh $number.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final photo = photos[_index];
    // Nền xem ảnh luôn đen nên dùng màu tối để chữ lỗi đủ tương phản.
    return Theme(
      data: AppTheme.dark,
      child: AppViewerFrame(
        title: 'Ảnh ${_index + 1} / ${photos.length}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: photos.length,
                physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                onPageChanged: (i) => setState(() {
                  _index = i;
                  _zoomed = false;
                }),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                  child: AppZoomPage(
                    onZoomChanged: (z) => setState(() => _zoomed = z),
                    child: AppPhoto(
                      source: AppPhotoSource(
                        widget.controller.photoUrl(photos[i].id),
                        widget.controller.photoHeaders,
                      ),
                      fit: BoxFit.contain,
                      label: 'Ảnh ${i + 1}',
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s3,
                children: [
                  _PhotoInfo(photo),
                  if (widget.editable)
                    ListenableBuilder(
                      listenable: widget.controller,
                      builder: (context, _) => AppButton(
                        label: 'Xoá ảnh ${_index + 1}',
                        icon: AppIcons.delete,
                        variant: AppButtonVariant.danger,
                        onPressed: widget.controller.busy.isEmpty
                            ? _onDelete
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoInfo extends StatelessWidget {
  const _PhotoInfo(this.photo);

  final DossierPhotoModel photo;

  @override
  Widget build(BuildContext context) {
    final takenAt = photo.takenAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s1,
      children: [
        _InfoLine(
          AppIcons.clock,
          takenAt == null ? 'Chưa rõ giờ chụp' : formatDateTime(takenAt),
        ),
        if (photo.address.isNotEmpty) _InfoLine(AppIcons.place, photo.address),
        for (final problem in photo.problems)
          _InfoLine(AppIcons.failed, problem, tone: AppTone.danger),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.icon, this.text, {this.tone = AppTone.onBrand});

  final IconData icon;
  final String text;
  final AppTone tone;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.s2,
    children: [
      Icon(icon, size: AppSize.icon, color: toneColor(context, tone)),
      Expanded(child: AppText(text, tone: tone, strong: true)),
    ],
  );
}
