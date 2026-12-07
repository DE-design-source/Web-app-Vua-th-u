import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/layout/app_viewer_frame.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:material_ui/material_ui.dart';

/// Mở xem ảnh lớn, vuốt qua lại; [subtitle] như "Nhà phố Hải Châu · 04/12".
Future<void> showLogViewer(
  BuildContext context, {
  required List<AppPhotoSource> photos,
  required List<AppPhotoSource> thumbs,
  required int start,
  required String subtitle,
}) => showAppViewer(
  context,
  (_) => LogViewer(
    photos: photos,
    thumbs: thumbs,
    start: start,
    subtitle: subtitle,
  ),
);

/// Ảnh lớn ở giữa, đầu trang "2 / 9 · tên dự án", dải ảnh nhỏ ở cuối để nhảy nhanh.
class LogViewer extends StatefulWidget {
  const LogViewer({
    super.key,
    required this.photos,
    required this.thumbs,
    required this.start,
    required this.subtitle,
  });

  final List<AppPhotoSource> photos;
  final List<AppPhotoSource> thumbs;
  final int start;
  final String subtitle;

  @override
  State<LogViewer> createState() => _LogViewerState();
}

class _LogViewerState extends State<LogViewer> {
  late final PageController _pages = PageController(initialPage: widget.start);
  late int _index = widget.start;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _onJump(int i) =>
      _pages.animateToPage(i, duration: AppMotion.fast, curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final title = [
      '${_index + 1} / ${photos.length}',
      if (widget.subtitle.isNotEmpty) widget.subtitle,
    ].join(' · ');
    return Theme(
      data: AppTheme.dark,
      child: AppViewerFrame(
        title: title,
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: photos.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => InteractiveViewer(
                  child: AppPhoto(
                    source: photos[i],
                    fit: BoxFit.contain,
                    label: 'Ảnh ${i + 1}',
                  ),
                ),
              ),
            ),
            if (photos.length > 1)
              SizedBox(
                height: AppSize.header + AppSpace.s4,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(AppSpace.s2),
                  itemCount: widget.thumbs.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpace.s2),
                  itemBuilder: (context, i) => _Thumb(
                    photo: widget.thumbs[i],
                    selected: i == _index,
                    label: 'Xem ảnh ${i + 1}',
                    onTap: () => _onJump(i),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.photo,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final AppPhotoSource photo;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: Material(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(
              color: selected ? c.accent : Colors.transparent,
              width: 2,
            ),
          ),
          child: Opacity(
            opacity: selected ? 1 : 0.55,
            child: InkWell(
              onTap: onTap,
              child: AppPhoto(source: photo, label: label),
            ),
          ),
        ),
      ),
    );
  }
}
