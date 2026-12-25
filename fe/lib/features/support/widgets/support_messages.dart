import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/widgets/support_house_card.dart';
import 'package:buildmap/shared/ui/app_chat.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Các tin của một câu hỏi, mới nhất ở dưới: thẻ hồ sơ, mốc ngày, bong bóng, tin hệ thống.
class SupportMessages extends StatelessWidget {
  const SupportMessages({
    super.key,
    required this.conversation,
    required this.statusLabel,
    required this.photo,
    required this.now,
    this.footer,
  });

  final SupportConversation conversation;
  final SupportStatusLabel statusLabel;
  final AppPhotoSource Function(int messageId) photo;
  final DateTime now;

  /// Khung cuối danh sách, vd ô đánh giá khi câu hỏi đã đóng.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final entries = _entries();
    // Danh sách lật ngược: luôn neo ở tin mới nhất, tin mới tới không phải cuộn.
    return ListView.separated(
      reverse: true,
      padding: const EdgeInsets.all(AppSpace.s4),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s3),
      itemBuilder: (context, index) => entries[entries.length - 1 - index],
    );
  }

  List<Widget> _entries() {
    final thread = conversation.thread;
    final messages = conversation.messages;
    final offHours = !conversation.hours.openNow;
    final lastUser = messages.lastIndexWhere(
      (m) => m.sender == SupportSender.user,
    );
    final house = thread.house;
    final out = <Widget>[
      if (house != null)
        SupportHouseCard(house: house, statusLabel: statusLabel),
    ];
    String? day;
    for (final (i, m) in messages.indexed) {
      final at = m.createdAt;
      final label = at == null ? null : _day(at);
      if (label != null && label != day) {
        day = label;
        out.add(_Note(label));
      }
      out.add(
        _Message(
          message: m,
          photo: m.hasPhoto ? photo(m.id) : null,
          footnote: offHours && i == lastUser
              ? 'Đã nhận · sẽ trả lời trong giờ làm việc'
              : null,
        ),
      );
    }
    if (footer case final f?) out.add(f);
    return out;
  }

  String _day(DateTime at) =>
      formatDate(at) == formatDate(now) ? 'Hôm nay' : formatDate(at);
}

class _Message extends StatelessWidget {
  const _Message({required this.message, this.photo, this.footnote});

  final SupportMessage message;
  final AppPhotoSource? photo;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final m = message;
    if (m.sender == SupportSender.system) return _Note(m.body);
    final at = m.createdAt;
    final source = photo;
    return AppChatBubble(
      text: m.body,
      mine: m.sender == SupportSender.user,
      label: switch (m.sender) {
        SupportSender.ai => 'Trợ lý Vua Thầu',
        SupportSender.staff when m.senderName.isNotEmpty => m.senderName,
        _ => null,
      },
      photo: source == null
          ? null
          : AppPhoto(source: source, label: 'Ảnh trong tin nhắn'),
      time: at == null ? null : formatClock(at),
      footnote: footnote,
    );
  }
}

/// Dòng giữa màn, chữ mờ: mốc ngày, tin hệ thống.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6),
    child: AppText(
      text,
      size: AppTextSize.caption,
      tone: AppTone.muted,
      align: TextAlign.center,
    ),
  );
}
