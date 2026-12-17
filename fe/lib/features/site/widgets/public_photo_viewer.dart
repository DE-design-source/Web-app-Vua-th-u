import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/layout/app_viewer_frame.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:material_ui/material_ui.dart';

/// Xem ảnh công trình công khai toàn màn hình, vuốt qua lại, chụm để phóng.
class PublicPhotoViewer extends StatefulWidget {
  const PublicPhotoViewer({
    super.key,
    required this.urls,
    required this.start,
    this.subtitle,
  });

  final List<String> urls;
  final int start;
  final String? subtitle;

  @override
  State<PublicPhotoViewer> createState() => _PublicPhotoViewerState();
}

class _PublicPhotoViewerState extends State<PublicPhotoViewer> {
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
  Widget build(BuildContext context) => Theme(
    data: AppTheme.dark,
    child: AppViewerFrame(
      title: '${_index + 1} / ${widget.urls.length}',
      subtitle: widget.subtitle,
      child: PageView.builder(
        controller: _pages,
        itemCount: widget.urls.length,
        physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
        onPageChanged: (i) => setState(() {
          _index = i;
          _zoomed = false;
        }),
        itemBuilder: (context, i) => AppZoomPage(
          onZoomChanged: (z) => setState(() => _zoomed = z),
          child: AppPhoto(
            source: AppPhotoSource(widget.urls[i], const {}),
            fit: BoxFit.contain,
            label: 'Ảnh ${i + 1}',
          ),
        ),
      ),
    ),
  );
}
