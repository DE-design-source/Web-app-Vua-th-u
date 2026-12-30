import 'package:buildmap/core/device/text_share.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_report_controller.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/features/contractor/widgets/account_report_photos.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:material_ui/material_ui.dart';

/// Báo cáo cho khách hàng (mẫu 30/12/2026): ảnh nhật ký kèm địa chỉ, lời nhắn, nút Chia sẻ mở bảng chia sẻ
/// của máy (lời nhắn + link báo cáo). Đóng trả về true.
class ContractorReportPage extends StatefulWidget {
  const ContractorReportPage({
    super.key,
    required this.repo,
    required this.projectId,
    required this.logId,
    this.share = shareText,
    this.copy = copyToClipboard,
    this.clock = DateTime.now,
  });

  final ContractorRepository repo;
  final int projectId;
  final int logId;
  final TextSharer share;
  final NtClipboard copy;
  final DateTime Function() clock;

  @override
  State<ContractorReportPage> createState() => _ContractorReportPageState();
}

class _ContractorReportPageState extends State<ContractorReportPage> {
  late final ContractorReportController _controller =
      ContractorReportController(
        widget.repo,
        projectId: widget.projectId,
        logId: widget.logId,
        share: widget.share,
        copy: widget.copy,
        clock: widget.clock,
      );
  final TextEditingController _message = TextEditingController();
  final GlobalKey _shareKey = GlobalKey();
  bool _filled = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onLoaded);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _message.dispose();
    super.dispose();
  }

  void _onLoaded() {
    if (_filled || _controller.report == null) return;
    _filled = true;
    _message.text = _controller.greeting();
  }

  /// Vùng của nút Chia sẻ trên màn hình: iPad neo bảng chia sẻ vào đây.
  Rect? _shareOrigin() {
    final box = _shareKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _onShare() async {
    final problem = await _controller.share(
      _message.text,
      origin: _shareOrigin(),
    );
    if (mounted && problem.isNotEmpty) showAppError(context, problem);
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
                key: _shareKey,
                label: 'Chia sẻ',
                icon: AccountIcons.shareReport,
                loading: controller.isSharing,
                onPressed: report == null || controller.isSharing
                    ? null
                    : _onShare,
              ),
            ),
            AppButton(
              label: 'Xong',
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
                  AccountReportPhotos(
                    address: report.address,
                    photoUrls: [
                      for (final p in report.photos)
                        widget.repo.webUrl('$p?size=small'),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s4),
                  AppTextField(
                    label: 'Lời nhắn (Không bắt buộc)',
                    controller: _message,
                    placeholder: 'Lời nhắn gửi chủ nhà',
                    maxLines: 6,
                  ),
                ],
              ),
      );
    },
  );
}
