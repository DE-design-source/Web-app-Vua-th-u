import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/storage/dossier_owner_store.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/customer_report_controller.dart';
import 'package:buildmap/features/dossier/customer_report_zalo.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/widgets/customer_report_owner.dart';
import 'package:buildmap/features/dossier/widgets/customer_report_preview.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_detail_extra_icons.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Báo cáo cho khách hàng: xem trước, lời nhắn, gửi cập nhật cho chủ nhà qua Zalo (bỏ qua được).
class CustomerReportPage extends StatefulWidget {
  const CustomerReportPage({
    super.key,
    required this.dossierId,
    required this.load,
    required this.photo,
    this.uploaded = false,
    this.owners = const DeviceDossierOwnerStore(),
    this.open = openReportUrl,
    this.copy = copyReportText,
    this.now = DateTime.now,
  });

  /// Mở màn báo cáo của hồ sơ [dossierId]; đóng trả về true.
  static Route<bool> route({
    required int dossierId,
    required Future<DossierDetailModel> Function() load,
    required ReportPhotoSource photo,
    bool uploaded = false,
  }) => MaterialPageRoute<bool>(
    builder: (_) => CustomerReportPage(
      dossierId: dossierId,
      load: load,
      photo: photo,
      uploaded: uploaded,
    ),
  );

  final int dossierId;
  final Future<DossierDetailModel> Function() load;
  final ReportPhotoSource photo;

  /// Mở ngay sau khi tải ảnh từ màn chụp.
  final bool uploaded;
  final DossierOwnerStore owners;
  final ReportUrlOpener open;
  final ReportClipboard copy;
  final DateTime Function() now;

  @override
  State<CustomerReportPage> createState() => _CustomerReportPageState();
}

class _CustomerReportPageState extends State<CustomerReportPage> {
  late final CustomerReportController _controller = CustomerReportController(
    dossierId: widget.dossierId,
    load: widget.load,
    owners: widget.owners,
    open: widget.open,
    copy: widget.copy,
    now: widget.now,
  );
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _message = TextEditingController();
  bool _filled = false;
  bool _ownerFilled = false;
  bool _messageTouched = false;
  bool _editing = true;
  String _phoneError = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    _name.addListener(_fillMessage);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _name.dispose();
    _phone.dispose();
    _message.dispose();
    super.dispose();
  }

  void _onChanged() {
    final controller = _controller;
    if (!_ownerFilled && controller.ownerLoaded) {
      _ownerFilled = true;
      // CTV đã bắt đầu gõ trong lúc đọc kho: giữ những gì đang gõ.
      if (_name.text.isEmpty && _phone.text.isEmpty) {
        _name.text = controller.owner.name;
        _phone.text = controller.owner.phone;
      }
      _editing = zaloPhone(_phone.text) == null;
    }
    if (!_filled && controller.detail != null) _filled = true;
    _fillMessage();
  }

  /// Soạn lại lời nhắn theo tên chủ nhà khi CTV chưa tự sửa.
  void _fillMessage() {
    if (_messageTouched || !_filled) return;
    _message.text = _controller.message(_name.text);
  }

  void _onPhoneChanged(String _) {
    if (_phoneError.isNotEmpty) setState(() => _phoneError = '');
  }

  Future<void> _onSend() async {
    final result = await _controller.send(
      message: _message.text,
      ownerName: _name.text,
      phone: _phone.text,
    );
    if (!mounted) return;
    if (result.phoneError.isNotEmpty) {
      setState(() {
        _editing = true;
        _phoneError = result.phoneError;
      });
      return;
    }
    if (_controller.owner.phone.isNotEmpty) {
      setState(() {
        _phone.text = _controller.owner.phone;
        _phoneError = '';
        _editing = false;
      });
    }
    if (result.notice.isNotEmpty) showAppSnackBar(context, result.notice);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final controller = _controller;
      final detail = controller.detail;
      final code = dossierCode(widget.dossierId);
      return AppPage(
        title: 'Báo cáo cho khách hàng',
        subtitle: widget.uploaded
            ? 'Bước cuối · gửi cập nhật hôm nay'
            : '$code · gửi cập nhật cho chủ nhà',
        bottom: detail == null
            ? null
            : Row(
                spacing: AppSpace.s2,
                children: [
                  Expanded(
                    child: AppButton(
                      label: controller.sent
                          ? 'Gửi lại qua Zalo'
                          : 'Gửi qua Zalo',
                      icon: AppExtraIcons.chat,
                      loading: controller.isSending,
                      onPressed: controller.isSending ? null : _onSend,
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
        body: detail == null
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
                  if (widget.uploaded) ...[
                    AppAlert(
                      'Đã tải ảnh lên hồ sơ $code\n'
                      'Gửi cập nhật cho chủ nhà qua Zalo, hoặc bấm Bỏ qua.',
                      tone: AppStatusTone.ok,
                    ),
                    const SizedBox(height: AppSpace.s4),
                  ],
                  const AppSectionHeader('XEM TRƯỚC BÁO CÁO', small: true),
                  const SizedBox(height: AppSpace.s2),
                  CustomerReportPreview(
                    detail: detail,
                    address: controller.address,
                    day: DateFormat('dd/MM').format(widget.now()),
                    photo: widget.photo,
                  ),
                  const SizedBox(height: AppSpace.s4),
                  const AppSectionHeader('GỬI CHO', small: true),
                  const SizedBox(height: AppSpace.s2),
                  CustomerReportOwner(
                    name: _name,
                    phone: _phone,
                    editing: _editing,
                    phoneError: _phoneError,
                    onEdit: () => setState(() => _editing = true),
                    onPhoneChanged: _onPhoneChanged,
                  ),
                  const SizedBox(height: AppSpace.s5),
                  AppTextField(
                    label: 'LỜI NHẮN',
                    controller: _message,
                    maxLines: 6,
                    hint: 'Bấm Gửi qua Zalo: app chép lời nhắn này, bạn dán vào khung chat với chủ nhà.',
                    onChanged: (_) => _messageTouched = true,
                  ),
                ],
              ),
      );
    },
  );
}
