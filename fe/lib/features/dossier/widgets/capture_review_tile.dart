import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/photo_check_controller.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// 1 ô ảnh ở màn xác nhận: số thứ tự, dấu AI (đạt / đang kiểm / chưa kiểm được);
/// ảnh AI báo lỗi viền vàng, dòng "… · chụp lại?" (bấm: bỏ ảnh, về máy ảnh chụp lại).
class CaptureReviewTile extends StatelessWidget {
  const CaptureReviewTile({
    super.key,
    required this.shot,
    required this.number,
    required this.check,
    required this.onRemove,
    required this.onRetake,
  });

  final ShotModel shot;
  final int number;
  final PhotoCheck? check;

  /// null khi đang tải lên.
  final VoidCallback? onRemove;
  final VoidCallback? onRetake;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final check = this.check;
    final bad = check?.state == PhotoCheckState.bad;
    return Semantics(
      label: 'Ảnh $number${check != null ? ': ${check.text}' : ''}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ColoredBox(
          color: bad ? c.accent : c.border,
          child: Padding(
            padding: EdgeInsets.all(bad ? AppSpace.s1 : 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppPhoto(bytes: shot.bytes, label: 'Ảnh $number'),
                  Positioned(
                    left: AppSpace.s1,
                    top: AppSpace.s1,
                    child: _Dot(
                      color: c.overlay,
                      child: AppText(
                        '$number',
                        size: AppTextSize.caption,
                        tone: AppTone.onBrand,
                        bold: true,
                      ),
                    ),
                  ),
                  if (check != null)
                    Positioned(
                      right: AppSpace.s1,
                      top: AppSpace.s1,
                      child: _StateMark(check.state),
                    ),
                  if (bad)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: InkWell(
                        onTap: onRetake,
                        child: ColoredBox(
                          color: c.overlay,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpace.s1),
                            child: AppText(
                              '${check?.text} · chụp lại?',
                              size: AppTextSize.caption,
                              tone: AppTone.onBrand,
                              bold: true,
                              maxLines: 2,
                              align: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Positioned(
                      right: AppSpace.s1,
                      bottom: AppSpace.s1,
                      child: Semantics(
                        container: true,
                        button: true,
                        label: 'Bỏ ảnh $number',
                        child: InkWell(
                          onTap: onRemove,
                          customBorder: const CircleBorder(),
                          child: _Dot(
                            color: c.overlay,
                            child: Icon(
                              AppIcons.delete,
                              size: AppFont.sm,
                              color: c.onBrand,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dấu kết quả AI ở góc trên phải.
class _StateMark extends StatelessWidget {
  const _StateMark(this.state);

  final PhotoCheckState state;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return switch (state) {
      PhotoCheckState.ok => _Dot(
        color: c.success,
        child: Icon(AppIcons.check, size: AppFont.sm, color: c.onBrand),
      ),
      PhotoCheckState.pending => _Dot(
        color: c.surface,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s1),
          child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
        ),
      ),
      PhotoCheckState.failed => _Dot(
        color: c.surface,
        child: Icon(AppIcons.clock, size: AppFont.sm, color: c.textMuted),
      ),
      PhotoCheckState.bad => const SizedBox.shrink(),
    };
  }
}

/// Ô tròn nhỏ trên ảnh.
class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: ColoredBox(
      color: color,
      child: SizedBox.square(
        dimension: AppSpace.s6,
        child: Center(child: child),
      ),
    ),
  );
}
