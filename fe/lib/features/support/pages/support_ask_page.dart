import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/support/support_ask_controller.dart';
import 'package:buildmap/features/support/support_topics.dart';
import 'package:buildmap/features/support/widgets/support_house_card.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bước 2 của câu hỏi mới: chọn hồ sơ (chủ đề "Một hồ sơ", luồng 3), nhập câu hỏi, gửi.
/// Gửi xong thì thay bằng trang chat của câu hỏi đó.
class SupportAskPage extends StatefulWidget {
  const SupportAskPage({
    super.key,
    required this.controller,
    required this.statusLabel,
    required this.contractor,
  });

  final SupportAskController controller;
  final SupportStatusLabel statusLabel;

  /// Nhà thầu: không có gợi ý điền sẵn, ô nhập ghi "Nhập câu hỏi…".
  final bool contractor;

  @override
  State<SupportAskPage> createState() => _SupportAskPageState();
}

class _SupportAskPageState extends State<SupportAskPage> {
  final TextEditingController _text = TextEditingController();

  SupportAskController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.loadHouses());
  }

  @override
  void dispose() {
    _text.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onSend() async {
    FocusScope.of(context).unfocus();
    final created = await _controller.submit(_text.text);
    if (!mounted) return;
    if (created == null) {
      showAppError(context, _controller.error);
      return;
    }
    await Navigator.pushReplacementNamed<Object?, Object?>(
      context,
      AppRoutes.supportThread(created.thread.id),
      arguments: created,
      result: true,
    );
  }

  void _onChip(String text) => _text.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );

  String get _title {
    if (_controller.needsHouse) return 'Hồ sơ nào?';
    return supportTopic(
          _controller.topic,
          contractor: widget.contractor,
        )?.title ??
        'Hỗ trợ Vua Thầu';
  }

  String get _hint {
    final house = _controller.house;
    if (_controller.needsHouse && house != null) {
      return 'Bạn muốn hỏi gì về ${house.code}?';
    }
    return widget.contractor ? 'Nhập câu hỏi…' : 'Tin nhắn';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => AppPage(
      title: _title,
      bottom: AppButton(
        label: 'Gửi câu hỏi',
        loading: _controller.sending,
        onPressed: _controller.sending ? null : () => unawaited(_onSend()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          if (_controller.needsHouse) ..._houses(),
          if (!widget.contractor) ...[
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (final chip in ctvSupportChips)
                  AppFilterChip(
                    label: chip,
                    selected: false,
                    onTap: () => _onChip(chip),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
          ],
          AppTextField(
            label: '',
            controller: _text,
            placeholder: _hint,
            maxLines: 5,
            maxLength: 2000,
          ),
        ],
      ),
    ),
  );

  List<Widget> _houses() {
    final c = _controller;
    return [
      const AppText(
        'Bước 2/2 · hồ sơ chưa xong xếp lên đầu',
        size: AppTextSize.small,
        tone: AppTone.muted,
      ),
      const SizedBox(height: AppSpace.s4),
      if (c.housesLoading)
        const AppLoading()
      else if (c.housesError.isNotEmpty)
        AppEmptyState.error(c.housesError, onRetry: c.loadHouses),
      for (final house in c.houses) ...[
        SupportHouseCard(
          house: house,
          statusLabel: widget.statusLabel,
          showPhotos: false,
          selected: house.id == c.houseId,
          onTap: () => c.selectHouse(house.id),
        ),
        const SizedBox(height: AppSpace.s3),
      ],
      const SizedBox(height: AppSpace.s2),
    ];
  }
}
