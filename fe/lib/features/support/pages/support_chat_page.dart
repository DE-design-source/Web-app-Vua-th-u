import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/support/support_chat_controller.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/support_topics.dart';
import 'package:buildmap/features/support/widgets/support_house_card.dart';
import 'package:buildmap/features/support/widgets/support_messages.dart';
import 'package:buildmap/features/support/widgets/support_photo_pick.dart';
import 'package:buildmap/features/support/widgets/support_rating.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_chat.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Chat một câu hỏi (Kiểu 1: đầu trang xanh đậm, ảnh đại diện "VT"); tự tải lại 5 giây một lần.
class SupportChatPage extends StatefulWidget {
  const SupportChatPage({
    super.key,
    required this.controller,
    required this.statusLabel,
    required this.contractor,
    this.pickPhoto = pickSupportPhoto,
    this.clock = DateTime.now,
  });

  final SupportChatController controller;
  final SupportStatusLabel statusLabel;
  final bool contractor;

  /// Chọn ảnh để gửi; null thì ẩn nút gửi ảnh.
  final SupportPhotoPicker? pickPhoto;
  final DateTime Function() clock;

  @override
  State<SupportChatPage> createState() => _SupportChatPageState();
}

class _SupportChatPageState extends State<SupportChatPage> {
  final TextEditingController _text = TextEditingController();

  SupportChatController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.load());
    _controller.startPolling();
  }

  @override
  void dispose() {
    _text.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onSend() async {
    final text = _text.text;
    if (text.trim().isEmpty) return;
    if (await _controller.send(text)) {
      _text.clear();
    } else {
      _reportError();
    }
  }

  Future<void> _onPhoto() async {
    final pick = widget.pickPhoto;
    if (pick == null) return;
    final photo = await pick();
    if (photo == null || !mounted) return;
    if (await _controller.sendPhoto(photo, _text.text)) {
      _text.clear();
    } else {
      _reportError();
    }
  }

  Future<void> _onRate(int rating, String note) async {
    if (await _controller.rate(rating, note)) {
      if (mounted) showAppSuccess(context, 'Đã gửi đánh giá.');
    } else {
      _reportError();
    }
  }

  Future<void> _onReopen() async {
    if (!await _controller.reopen()) _reportError();
  }

  void _reportError() {
    final error = _controller.actionError;
    if (mounted && error.isNotEmpty) showAppError(context, error);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final data = _controller.data;
      final (title, subtitle) = _header(data);
      return AppPage(
        title: title,
        subtitle: subtitle,
        titleLeading: const AppChatAvatar('VT'),
        body: Column(
          children: [
            Expanded(child: _body(data)),
            if (data != null && !data.thread.needsRating) _composer(),
          ],
        ),
      );
    },
  );

  (String, String?) _header(SupportConversation? data) {
    if (data == null) return ('Hỗ trợ Vua Thầu', null);
    final t = data.thread;
    if (t.staffName.isNotEmpty) {
      final who = t.topic == supportMoneyTopic ? 'Kế toán' : 'Hỗ trợ Vua Thầu';
      return ('$who · ${t.title}', '${t.staffName} đang xử lý');
    }
    final hours = data.hours;
    return (
      'Hỗ trợ Vua Thầu',
      hours.openNow
          ? 'Thường trả lời trong 15 phút'
          : 'Ngoài giờ, trả lời từ ${hours.nextOpen}',
    );
  }

  Widget _composer() => AppChatComposer(
    controller: _text,
    placeholder: widget.contractor ? 'Nhập câu hỏi…' : 'Tin nhắn',
    sending: _controller.sending,
    onSend: () => unawaited(_onSend()),
    onAttach: widget.pickPhoto == null ? null : () => unawaited(_onPhoto()),
  );

  Widget _body(SupportConversation? data) {
    if (data == null) {
      return _controller.loading
          ? const AppLoading()
          : AppEmptyState.error(_controller.error, onRetry: _controller.load);
    }
    return ColoredBox(
      color: AppColors.of(context).bg,
      child: SupportMessages(
        conversation: data,
        statusLabel: widget.statusLabel,
        photo: _controller.photo,
        now: widget.clock(),
        footer: data.thread.needsRating
            ? SupportRating(
                busy: _controller.sending,
                onRate: (r, n) => unawaited(_onRate(r, n)),
                onReopen: () => unawaited(_onReopen()),
              )
            : null,
      ),
    );
  }
}
