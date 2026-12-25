import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bong bóng tin nhắn: tin của mình bên phải nền xanh, tin của người khác bên trái nền trắng có viền.
class AppChatBubble extends StatelessWidget {
  const AppChatBubble({
    super.key,
    required this.text,
    required this.mine,
    this.label,
    this.photo,
    this.time,
    this.footnote,
  });

  final String text;
  final bool mine;

  /// Tên người gửi phía trên bong bóng (vd "Trợ lý Vua Thầu").
  final String? label;

  /// Ảnh đính kèm, hiện trên chữ.
  final Widget? photo;
  final String? time;

  /// Dòng nhỏ dưới bong bóng (vd "Đã nhận · sẽ trả lời trong giờ làm việc").
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final width = MediaQuery.sizeOf(context).width * 0.78;
    final inner = width - AppSpace.s3 * 2;
    final p = photo;
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: width),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s3,
        vertical: AppSpace.s2,
      ),
      decoration: BoxDecoration(
        color: mine ? c.primary : c.surface,
        border: mine ? null : Border.all(color: c.border),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s1,
        children: [
          if (p != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: SizedBox(width: inner, height: inner * 0.75, child: p),
            ),
          if (text.isNotEmpty)
            Text(
              text,
              style: TextStyle(
                fontSize: AppFont.md,
                height: AppFont.lineNormal,
                color: mine ? c.onPrimary : c.text,
              ),
            ),
          if (time case final t?)
            Text(
              t,
              style: TextStyle(
                fontSize: AppFont.xs,
                color: mine ? c.onBrandMuted : c.textMuted,
              ),
            ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: mine
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      spacing: AppSpace.s1,
      children: [
        if (label case final l?)
          AppText(l, size: AppTextSize.caption, tone: AppTone.muted),
        bubble,
        if (footnote case final f?)
          AppText(f, size: AppTextSize.caption, tone: AppTone.muted),
      ],
    );
  }
}

/// Thanh soạn tin dưới trang chat (đặt cuối thân trang để nổi trên bàn phím):
/// nút gửi ảnh (nếu có), ô nhập, nút gửi.
class AppChatComposer extends StatelessWidget {
  const AppChatComposer({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.onSend,
    this.onAttach,
    this.sending = false,
  });

  final TextEditingController controller;
  final String placeholder;
  final VoidCallback onSend;
  final VoidCallback? onAttach;
  final bool sending;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final row = Row(
      spacing: AppSpace.s1,
      children: [
        if (onAttach case final attach?)
          AppIconButton(
            icon: AppIcons.addPhoto,
            label: 'Gửi ảnh',
            color: c.primary,
            onPressed: sending ? null : attach,
          ),
        Expanded(
          child: Semantics(
            label: placeholder,
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: placeholder),
            ),
          ),
        ),
        AppIconButton(
          icon: AppIcons.send,
          label: 'Gửi',
          color: c.primary,
          onPressed: sending ? null : onSend,
        ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(padding: const EdgeInsets.all(AppSpace.s2), child: row),
      ),
    );
  }
}

/// Ảnh đại diện tròn nhỏ ở đầu trang chat: nền vàng, chữ tắt xanh đậm (vd "VT").
class AppChatAvatar extends StatelessWidget {
  const AppChatAvatar(this.initials, {super.key});

  final String initials;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      width: AppSize.iconLg,
      height: AppSize.iconLg,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: AppFont.sm,
          fontWeight: AppFont.bold,
          color: c.onAccent,
        ),
      ),
    );
  }
}

/// Nút chỉ có icon, kèm chấm đỏ khi có tin chưa xem (vd nút Hỗ trợ ở đầu trang).
class AppDotIconButton extends StatelessWidget {
  const AppDotIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.dot,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool dot;
  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: label,
    color: color,
    icon: Badge(
      isLabelVisible: dot,
      smallSize: AppSpace.s2,
      backgroundColor: AppColors.of(context).danger,
      child: Icon(icon),
    ),
  );
}
