import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_form_controller.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_detail_media.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Hình ảnh dự án: lưới 2 cột, ảnh bìa ở ô đầu, tối đa 20 ảnh.
class FormPhotos extends StatelessWidget {
  const FormPhotos({super.key, required this.controller, required this.onAdd});

  final ContractorFormController controller;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final busy = controller.isBusy;
    final photos = controller.photos;
    final have = controller.existingPhotos;
    final canAdd = controller.canAddPhotos;
    return AppFieldFrame(
      label: 'Hình ảnh dự án',
      hint: have > 0
          ? 'Dự án đã có $have ảnh · thêm tối đa '
                '${ntMaxProjectPhotos - have} ảnh'
          : 'Ảnh bìa đặt ở ô đầu tiên · tối đa $ntMaxProjectPhotos ảnh',
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: AppSpace.s2,
        crossAxisSpacing: AppSpace.s2,
        childAspectRatio: 4 / 3,
        children: [
          for (final (i, bytes) in photos.indexed)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppPhoto(bytes: bytes, label: 'Ảnh dự án ${i + 1}'),
                  if (i == 0 && have == 0)
                    const Positioned(
                      left: AppSpace.s2,
                      top: AppSpace.s2,
                      child: AppPill('Ảnh bìa', onPhoto: true),
                    ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: AppCornerAction(
                      child: AppIconButton(
                        icon: AppIcons.close,
                        label: 'Bỏ ảnh ${i + 1}',
                        onPressed: busy
                            ? null
                            : () => controller.removePhoto(i),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (canAdd)
            _AddTile(main: photos.isEmpty, onTap: busy ? null : onAdd),
          if (canAdd && photos.isEmpty)
            _AddTile(main: false, onTap: busy ? null : onAdd),
        ],
      ),
    );
  }
}

/// Ô thêm ảnh: ô đầu nền xanh nhạt "Tải ảnh lên", ô sau chỉ có icon.
class _AddTile extends StatelessWidget {
  const _AddTile({required this.main, required this.onTap});

  final bool main;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: 'Tải ảnh dự án lên',
      excludeSemantics: true,
      child: Material(
        color: main ? c.primaryTint : c.surfaceAlt,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: main ? c.primary : c.borderStrong),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpace.s1,
            children: [
              Icon(
                main ? AppIcons.upload : AppIcons.gallery,
                color: main ? c.primary : c.textSubtle,
              ),
              if (main)
                const AppText(
                  'Tải ảnh lên',
                  size: AppTextSize.small,
                  tone: AppTone.primary,
                  strong: true,
                  maxLines: 1,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
