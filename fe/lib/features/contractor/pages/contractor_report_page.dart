import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_report_controller.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/features/contractor/widgets/account_report_owner.dart';
import 'package:buildmap/features/contractor/widgets/account_report_preview.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

/// Báo cáo cho khách hàng: xem trước, gửi link nhật ký cho chủ nhà qua Zalo. Đóng trả về true.
class ContractorReportPage extends StatefulWidget {
  const ContractorReportPage({
    super.key,
    required this.repo,
    required this.projectId,
    required this.logId,
    this.uploaded = 0,
    this.settings = const DeviceContractorSettingsStore(),
    this.open = openExternalUrl,
    this.copy = copyToClipboard,
    this.clock = DateTime.now,
  });

  final ContractorRepository repo;
  final int projectId;
  final int logId;

  /// Số ảnh + video vừa tải lên (hiện dải "Đã tải lên N ảnh/video."); 0 khi mở từ nhật ký cũ.
  final int uploaded;
  final ContractorSettingsStore settings;
  final NtUrlOpener open;
  final NtClipboard copy;
  final DateTime Function() clock;

  @override
  State<ContractorReportPage> createState() => _ContractorReportPageState();
}

class _ContractorReportPageState extends State<ContractorReportPage> {
  late final ContractorReportController _controller =
      ContractorReportController(
        widget.repo,
        widget.settings,
        projectId: widget.projectId,
        logId: widget.logId,
        open: widget.open,
        copy: widget.copy,
        clock: widget.clock,
      );
  final TextEditingController _message = TextEditingController();
  final TextEditingController _owner = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  bool _filled = false;
  bool _messageTouched = false;
  bool _editingOwner = true;
  String _phoneError = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onLoaded);
    _owner.addListener(_fillMessage);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _message.dispose();
    _owner.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _onLoaded() {
    if (_filled || _controller.report == null) return;
    _filled = true;
    final o = _controller.owner;
    _owner.text = o.name;
    _phone.text = o.phone;
    _editingOwner = zaloPhone(o.phone) == null;
    _fillMessage();
  }

  void _fillMessage() {
    if (_messageTouched || !_filled) return;
    _message.text = _controller.greeting(_owner.text);
  }

  void _onPhoneChanged(String _) {
    if (_phoneError.isNotEmpty) setState(() => _phoneError = '');
  }

  Future<void> _onSend() async {
    final result = await _controller.send(
      message: _message.text,
      ownerName: _owner.text,
      phone: _phone.text,
    );
    if (!mounted || result.message.isEmpty) return;
    if (!result.ok) {
      setState(() {
        _editingOwner = true;
        _phoneError = result.message;
      });
      showAppError(context, 'SĐT chưa đúng, kiểm tra lại ô báo đỏ.');
      return;
    }
    setState(() {
      _phone.text = _controller.owner.phone;
      _editingOwner = zaloPhone(_phone.text) == null;
    });
    // Không mở được Zalo: lời nhắn đã chép nhưng chưa gửi, báo đỏ để người dùng tự gửi.
    if (_controller.openedZalo) {
      showAppSuccess(context, result.message);
    } else {
      showAppError(context, result.message);
    }
  }

  Future<void> _onCopy() async {
    final message = await _controller.copyLink();
    if (mounted) showAppSuccess(context, message);
  }

  Future<void> _onOpen() async {
    final opened = await _controller.openInBrowser();
    if (!opened && mounted) {
      showAppError(context, 'Không mở được trình duyệt.');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final controller = _controller;
      final report = controller.report;
      return AppPage(
        title: 'Báo cáo cho khách hàng',
        subtitle: 'Bước cuối · gửi cập nhật ${controller.dayLabel}',
        bottom: Row(
          spacing: AppSpace.s2,
          children: [
            Expanded(
              child: AppButton(
                label: 'Gửi khách hàng',
                icon: AccountIcons.chat,
                loading: controller.isSending,
                onPressed: report == null || controller.isSending
                    ? null
                    : _onSend,
              ),
            ),
            AppButton(
              label: controller.sent ? 'Xong' : 'Bỏ qua',
              variant: AppButtonVariant.ghost,
              expand: false,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
        body: report == null
            ? (controller.error.isNotEmpty && !controller.isLoading
                  ? AppEmptyState.error(
                      controller.error,
                      onRetry: controller.load,
                    )
                  : const AppLoading())
            : ListView(
                padding: const EdgeInsets.all(AppSpace.s4),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  if (widget.uploaded > 0) ...[
                    AppAlert(
                      'Đã tải lên ${widget.uploaded} ảnh/video. Gửi link cho chủ nhà xem tiến độ ${controller.dayLabel}.',
                      tone: AppStatusTone.ok,
                    ),
                    const SizedBox(height: AppSpace.s4),
                  ],
                  const AppSectionHeader('Xem trước báo cáo', small: true),
                  const SizedBox(height: AppSpace.s2),
                  AccountReportPreview(
                    report: report,
                    photoUrls: [
                      for (final p in report.photos)
                        widget.repo.webUrl('$p?size=small'),
                    ],
                    categories: controller.categories,
                    url: controller.url,
                    onCopy: _onCopy,
                    onOpen: _onOpen,
                  ),
                  const SizedBox(height: AppSpace.s4),
                  const AppSectionHeader('Gửi cho', small: true),
                  const SizedBox(height: AppSpace.s2),
                  AccountReportOwner(
                    name: _owner,
                    phone: _phone,
                    editing: _editingOwner,
                    phoneError: _phoneError,
                    onEdit: () => setState(() => _editingOwner = true),
                    onPhoneChanged: _onPhoneChanged,
                  ),
                  const SizedBox(height: AppSpace.s4),
                  const AppSectionHeader('Lời nhắn', small: true),
                  const SizedBox(height: AppSpace.s2),
                  AppTextField(
                    label: '',
                    controller: _message,
                    placeholder: 'Lời nhắn gửi chủ nhà',
                    maxLines: 6,
                    onChanged: (_) => _messageTouched = true,
                  ),
                ],
              ),
      );
    },
  );
}
