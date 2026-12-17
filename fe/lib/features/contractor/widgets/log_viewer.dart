import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/layout/app_viewer_frame.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thông tin dưới ảnh: có GPS hay không, giờ chụp, địa chỉ.
class LogViewerInfo {
  const LogViewerInfo({required this.gps, required this.when, this.place = ''});

  final bool gps;

  /// "Chủ Nhật, 22/11/2026 · 08:19"
  final String when;
  final String place;
}

/// Mở xem ảnh lớn, vuốt qua lại; [subtitle] như "Nhà phố Hải Châu · 04/12".
Future<void> showLogViewer(
  BuildContext context, {
  required List<AppPhotoSource> photos,
  required List<AppPhotoSource> thumbs,
  required int start,
  required String subtitle,
  LogViewerInfo? info,
}) => showAppViewer(
  context,
  (_) => LogViewer(
    photos: photos,
    thumbs: thumbs,
    start: start,
    subtitle: subtitle,
    info: info,
  ),
);

/// Đầu trang "2 / 9" và tên dự án; ảnh lớn có nút trước / sau; thông tin nhật ký; dải ảnh nhỏ để nhảy nhanh.
class LogViewer extends StatefulWidget {
  const LogViewer({
    super.key,
    required this.photos,
    required this.thumbs,
    required this.start,
    required this.subtitle,
    this.info,
  });

  final List<AppPhotoSource> photos;
  final List<AppPhotoSource> thumbs;
  final int start;
  final String subtitle;
  final LogViewerInfo? info;

  @override
  State<LogViewer> createState() => _LogViewerState();
}

class _LogViewerState extends State<LogViewer> {
  late final PageController _pages = PageController(initialPage: widget.start);
  late int _index = widget.start;
  bool _zoomed =
      false; // đang phóng ảnh: khoá vuốt sang ảnh khác để kéo xem chỗ khác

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
    final info = widget.info;
    return Theme(
      data: AppTheme.dark,
      child: AppViewerFrame(
        title: '${_index + 1} / ${photos.length}',
        subtitle: widget.subtitle,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: photos.length,
                      physics: _zoomed
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      onPageChanged: (i) => setState(() {
                        _index = i;
                        _zoomed = false;
                      }),
                      itemBuilder: (context, i) => AppZoomPage(
                        onZoomChanged: (z) => setState(() => _zoomed = z),
                        child: AppPhoto(
                          source: photos[i],
                          fit: BoxFit.contain,
                          label: 'Ảnh ${i + 1}',
                        ),
                      ),
                    ),
                  ),
                  if (_index > 0)
                    Positioned(
                      left: AppSpace.s2,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: AppCameraRoundButton(
                          icon: AppIcons.previous,
                          label: 'Ảnh trước',
                          onPressed: () => _onJump(_index - 1),
                        ),
                      ),
                    ),
                  if (_index < photos.length - 1)
                    Positioned(
                      right: AppSpace.s2,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: AppCameraRoundButton(
                          icon: AppIcons.next,
                          label: 'Ảnh tiếp theo',
                          onPressed: () => _onJump(_index + 1),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (info != null) _Info(info: info),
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

class _Info extends StatelessWidget {
  const _Info({required this.info});

  final LogViewerInfo info;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.s4,
      AppSpace.s3,
      AppSpace.s4,
      AppSpace.s2,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s1,
      children: [
        Row(
          spacing: AppSpace.s2,
          children: [
            if (info.gps) const AppPill('Có GPS', tone: AppStatusTone.ok),
            Expanded(
              child: AppText(info.when, size: AppTextSize.small, strong: true),
            ),
          ],
        ),
        if (info.place.isNotEmpty)
          AppText(info.place, size: AppTextSize.caption, tone: AppTone.muted),
      ],
    ),
  );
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
