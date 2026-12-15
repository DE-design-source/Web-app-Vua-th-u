import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Hồ sơ đã gửi, đang chờ duyệt: nút "Sửa ảnh" trong 1 tiếng sau khi gửi
/// (thêm, xoá ảnh và video như lúc soạn); hết hạn thì báo đã khoá.
class DossierPhotoEdit extends StatefulWidget {
  const DossierPhotoEdit({super.key, required this.controller});

  final DossierDetailController controller;

  @override
  State<DossierPhotoEdit> createState() => _DossierPhotoEditState();
}

class _DossierPhotoEditState extends State<DossierPhotoEdit> {
  DossierDetailController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.onPhotoEditLocked = _onLocked;
  }

  @override
  void dispose() {
    if (_controller.onPhotoEditLocked == _onLocked) {
      _controller.onPhotoEditLocked = null;
    }
    super.dispose();
  }

  void _onLocked() {
    if (!mounted) return;
    showAppSnackBar(context, 'Đã hết 1 tiếng sau khi gửi, đã khoá sửa ảnh.');
  }

  void _onStart() {
    if (!_controller.startPhotoEdit()) {
      return showAppError(context, 'Đã hết 1 tiếng, không sửa ảnh được nữa.');
    }
    showAppSuccess(context, 'Đã mở sửa ảnh: thêm, xoá ảnh và video.');
  }

  void _onStop() {
    _controller.stopPhotoEdit();
    showAppSuccess(context, 'Đã xong sửa ảnh.');
  }

  @override
  Widget build(BuildContext context) {
    final until = _controller.photoEditUntil;
    if (until == null) {
      return Row(
        spacing: AppSpace.s2,
        children: [
          Icon(
            AppIcons.lock,
            size: AppSize.icon,
            color: AppColors.of(context).textMuted,
          ),
          const Expanded(
            child: AppText('Đã khoá sửa ảnh', tone: AppTone.muted),
          ),
        ],
      );
    }
    final time = formatClock(until);
    final editing = _controller.editingPhotos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        AppButton(
          label: editing ? 'Xong sửa ảnh' : 'Sửa ảnh',
          icon: editing ? AppIcons.done : AppIcons.camera,
          variant: AppButtonVariant.secondary,
          onPressed: _controller.busy.isEmpty
              ? (editing ? _onStop : _onStart)
              : null,
        ),
        AppText(
          editing
              ? 'Đang sửa ảnh: thêm, xoá ảnh và video. '
                    'Còn sửa được tới $time.'
              : 'Còn sửa được tới $time.',
          tone: AppTone.muted,
        ),
      ],
    );
  }
}
