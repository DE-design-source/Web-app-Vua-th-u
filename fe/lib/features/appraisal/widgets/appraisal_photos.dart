import 'dart:async';

import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:buildmap/shared/layout/app_viewer_frame.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:material_ui/material_ui.dart';

/// Lưới ảnh nhỏ của công trình, 3 cột; bấm một ảnh để xem lớn, vuốt qua lại.
class AppraisalPhotoGrid extends StatelessWidget {
  const AppraisalPhotoGrid({
    super.key,
    required this.photos,
    required this.repository,
  });

  final List<AppraisalPhotoModel> photos;
  final AppraisalRepository repository;

  void _onOpen(BuildContext context, int index) => unawaited(
    showAppViewer(
      context,
      (_) => AppraisalPhotoViewer(
        photos: photos,
        repository: repository,
        start: index,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return const AppEmptyState(title: 'Chưa có ảnh', icon: AppIcons.image);
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: photos.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: AppSpace.s2,
        crossAxisSpacing: AppSpace.s2,
      ),
      itemBuilder: (context, i) => AppPhotoTile(
        photo: AppPhoto(
          source: AppPhotoSource(
            repository.photoUrl(photos[i].id, size: AppraisalPhotoSize.thumb),
            repository.photoHeaders,
          ),
          label: 'Ảnh ${i + 1}',
        ),
        onTap: () => _onOpen(context, i),
      ),
    );
  }
}

/// Xem ảnh lớn toàn màn hình, vuốt qua lại, chụm để phóng; giờ chụp ở dưới tiêu đề.
class AppraisalPhotoViewer extends StatefulWidget {
  const AppraisalPhotoViewer({
    super.key,
    required this.photos,
    required this.repository,
    required this.start,
  });

  final List<AppraisalPhotoModel> photos;
  final AppraisalRepository repository;
  final int start;

  @override
  State<AppraisalPhotoViewer> createState() => _AppraisalPhotoViewerState();
}

class _AppraisalPhotoViewerState extends State<AppraisalPhotoViewer> {
  late final PageController _pages = PageController(initialPage: widget.start);
  late int _index = widget.start;
  bool _zoomed =
      false; // đang phóng ảnh: khoá vuốt sang ảnh khác để kéo xem chỗ khác

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final photo = photos[_index];
    final time = switch (photo.takenAt) {
      final at? => formatDateTime(at),
      null => photo.time,
    };
    return Theme(
      data: AppTheme.dark,
      child: AppViewerFrame(
        title: 'Ảnh ${_index + 1} / ${photos.length}',
        subtitle: time.isEmpty ? null : 'Chụp lúc $time',
        child: PageView.builder(
          controller: _pages,
          itemCount: photos.length,
          physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
          onPageChanged: (i) => setState(() {
            _index = i;
            _zoomed = false;
          }),
          itemBuilder: (context, i) => AppZoomPage(
            onZoomChanged: (z) => setState(() => _zoomed = z),
            child: AppPhoto(
              source: AppPhotoSource(
                widget.repository.photoUrl(photos[i].id),
                widget.repository.photoHeaders,
              ),
              fit: BoxFit.contain,
              label: 'Ảnh ${i + 1}',
            ),
          ),
        ),
      ),
    );
  }
}
