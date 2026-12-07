import 'dart:typed_data';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Ảnh trên máy chủ, cần header đăng nhập.
class AppPhotoSource {
  const AppPhotoSource(this.url, this.headers);

  final String url;
  final Map<String, String> headers;
}

class AppPhoto extends StatelessWidget {
  const AppPhoto({
    super.key,
    this.source,
    this.bytes,
    this.fit = BoxFit.cover,
    this.label = 'Ảnh công trình',
  });

  final AppPhotoSource? source;
  final Uint8List? bytes;
  final BoxFit fit;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final placeholder = ColoredBox(
      color: c.surfaceAlt,
      child: Center(child: Icon(AppIcons.image, color: c.textSubtle)),
    );
    final data = bytes;
    if (data != null) {
      return Image.memory(
        data,
        fit: fit,
        cacheWidth: 400,
        gaplessPlayback: true,
        semanticLabel: label,
        errorBuilder: (_, _, _) => placeholder,
      );
    }
    final remote = source;
    if (remote == null) return placeholder;
    return Image.network(
      remote.url,
      headers: remote.headers,
      fit: fit,
      semanticLabel: label,
      errorBuilder: (_, _, _) => placeholder,
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : placeholder,
    );
  }
}

/// Ô ảnh vuông bo góc; [problem] hiện viền và dấu cảnh báo.
class AppPhotoTile extends StatelessWidget {
  const AppPhotoTile({
    super.key,
    required this.photo,
    this.problem = false,
    this.onTap,
    this.badge,
  });

  final AppPhoto photo;
  final bool problem;
  final VoidCallback? onTap;
  final IconData? badge;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final icon = problem ? AppIcons.bad : badge;
    return AspectRatio(
      aspectRatio: 1,
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: problem ? c.danger : c.border),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              photo,
              if (icon != null)
                Positioned(
                  right: AppSpace.s1,
                  top: AppSpace.s1,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: c.surface,
                      shape: const CircleBorder(),
                    ),
                    child: Icon(
                      icon,
                      size: AppSize.icon,
                      color: problem ? c.danger : c.success,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
