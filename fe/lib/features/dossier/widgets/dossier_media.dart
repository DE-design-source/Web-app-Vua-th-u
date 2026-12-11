import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/pages/customer_report_page.dart';
import 'package:buildmap/features/dossier/widgets/photo_viewer.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_detail_extra_icons.dart';
import 'package:buildmap/shared/ui/app_detail_photo.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

class _Photo extends StatelessWidget {
  const _Photo(this.controller, this.id, this.number);

  final DossierDetailController controller;
  final int id;
  final int number;

  @override
  Widget build(BuildContext context) => AppPhoto(
    source: AppPhotoSource(
      controller.photoUrl(id, card: true),
      controller.photoHeaders,
    ),
    label: 'Ảnh $number',
  );
}

/// Khối ảnh ghép đầu trang; có nút thu gọn chỉ còn lưới ảnh.
class DossierGallery extends StatefulWidget {
  const DossierGallery({
    super.key,
    required this.controller,
    required this.detail,
  });

  final DossierDetailController controller;
  final DossierDetailModel detail;

  @override
  State<DossierGallery> createState() => _DossierGalleryState();
}

class _DossierGalleryState extends State<DossierGallery> {
  bool _isCollapsed = false;

  @override
  Widget build(BuildContext context) {
    final photos = widget.detail.photos;
    return AppPhotoMosaic(
      photos: [
        for (final (i, photo) in photos.take(5).indexed)
          _Photo(widget.controller, photo.id, i + 1),
      ],
      collapsed: _isCollapsed,
      toggleLabel: _isCollapsed ? 'Xem ảnh lớn' : 'Thu gọn ảnh',
      onToggle: () => setState(() => _isCollapsed = !_isCollapsed),
      onOpen: (i) => showPhotoViewer(
        context,
        controller: widget.controller,
        detail: widget.detail,
        index: i,
      ),
    );
  }
}

/// "ẢNH · v/t ĐẠT": lưới 3 cột, dấu đạt/lỗi, nút xoá, nút chụp thêm.
class DossierPhotos extends StatelessWidget {
  const DossierPhotos({
    super.key,
    required this.controller,
    required this.detail,
    required this.maxPhotos,
    required this.onAdd,
  });

  final DossierDetailController controller;
  final DossierDetailModel detail;
  final int maxPhotos;
  final VoidCallback onAdd;

  Future<void> _onDelete(BuildContext context, int index) async {
    final ok = await confirmDeletePhoto(context, index + 1);
    if (ok) await controller.deletePhoto(detail.photos[index].id);
  }

  /// Màn Báo cáo cho khách hàng: xem trước, gửi cập nhật cho chủ nhà qua Zalo.
  Future<void> _onReport(BuildContext context) => Navigator.push(
    context,
    CustomerReportPage.route(
      dossierId: controller.id,
      load: () async => controller.detail ?? detail,
      photo: (id) => AppPhotoSource(
        controller.photoUrl(id, card: true),
        controller.photoHeaders,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final photos = detail.photos;
    final idle = controller.busy.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        AppSectionHeader(
          'ẢNH · ${detail.validPhotos}/${photos.length} ĐẠT',
          trailing: 'tối đa $maxPhotos',
          small: true,
        ),
        if (photos.isNotEmpty)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: AppSpace.s2,
              crossAxisSpacing: AppSpace.s2,
            ),
            itemCount: photos.length,
            itemBuilder: (context, index) => AppNumberedPhotoTile(
              photo: _Photo(controller, photos[index].id, index + 1),
              number: '${index + 1}'.padLeft(2, '0'),
              ok: photos[index].problems.isEmpty,
              onTap: () => showPhotoViewer(
                context,
                controller: controller,
                detail: detail,
                index: index,
              ),
              action: detail.editable
                  ? AppIconButton(
                      icon: AppIcons.delete,
                      label: 'Xoá ảnh ${index + 1}',
                      color: AppColors.of(context).onBrand,
                      onPressed: idle ? () => _onDelete(context, index) : null,
                    )
                  : null,
            ),
          ),
        if (detail.editable && photos.length < maxPhotos)
          AppButton(
            label: 'Chụp thêm bằng camera',
            icon: AppIcons.camera,
            variant: AppButtonVariant.brand,
            onPressed: idle ? onAdd : null,
          ),
        if (photos.isNotEmpty)
          AppButton(
            label: 'Gửi cập nhật cho chủ nhà qua Zalo',
            icon: AppExtraIcons.chat,
            variant: AppButtonVariant.secondary,
            onPressed: () => _onReport(context),
          ),
      ],
    );
  }
}
