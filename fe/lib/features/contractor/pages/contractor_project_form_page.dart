import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_form_controller.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/pages/contractor_pin_page.dart';
import 'package:buildmap/features/contractor/widgets/form_address.dart';
import 'package:buildmap/features/contractor/widgets/form_details.dart';
import 'package:buildmap/features/contractor/widgets/form_photos.dart';
import 'package:buildmap/features/contractor/widgets/form_pick_sheet.dart';
import 'package:buildmap/features/contractor/widgets/form_save_bar.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Chọn ảnh từ thư viện; [room] là số ảnh còn thêm được.
typedef FormPhotoPicker = Future<List<Uint8List>> Function(int room);

/// Thư viện chỉ cho chọn tối đa [room] ảnh (web không giới hạn được: đọc thêm 1 ảnh để màn hình
/// biết là chọn quá và báo "Chỉ thêm được ... ảnh nữa", không đọc hết ảnh thừa vào bộ nhớ).
Future<List<Uint8List>> pickGalleryPhotos(int room) async {
  if (room <= 0) return const [];
  final files = await ImagePicker().pickMultiImage(
    maxWidth: 2000,
    maxHeight: 2000,
    imageQuality: 85,
    limit: room,
  );
  return [for (final f in files.take(room + 1)) await f.readAsBytes()];
}

/// Đăng tải dự án mới / Sửa dự án. Trả NtProject đã lưu, null nếu thoát.
class ContractorProjectFormPage extends StatefulWidget {
  const ContractorProjectFormPage({
    super.key,
    required this.repo,
    this.project,
    this.existingPhotos,
    this.pickPhotos = pickGalleryPhotos,
    this.location = const DeviceLocationService(),
    this.tileUrl = Env.mapTileUrl,
  });

  final ContractorRepository repo;
  final NtProject? project;

  /// Số ảnh dự án đã có; null khi sửa thì tự đếm qua chi tiết dự án.
  final int? existingPhotos;
  final FormPhotoPicker pickPhotos;
  final LocationService location;
  final String tileUrl;

  @override
  State<ContractorProjectFormPage> createState() =>
      _ContractorProjectFormPageState();
}

class _ContractorProjectFormPageState extends State<ContractorProjectFormPage> {
  late final ContractorFormController _controller = ContractorFormController(
    widget.repo,
    project: widget.project,
    existingPhotos: widget.existingPhotos,
  );
  late final TextEditingController _name = TextEditingController(
    text: _controller.name,
  );
  late final TextEditingController _street = TextEditingController(
    text: _controller.street,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.start());
  }

  @override
  void dispose() {
    _controller.dispose();
    _name.dispose();
    _street.dispose();
    super.dispose();
  }

  Future<void> _onPickProvince() async {
    final message = await _controller.loadDivisions();
    if (!mounted) return;
    if (message.isNotEmpty) return showAppError(context, message);
    final value = await showFormPickSheet(
      context,
      title: 'Tỉnh / Thành phố',
      items: _controller.provinceNames,
      hint: 'Tìm tỉnh, thành phố',
    );
    if (value != null) _controller.setProvince(value);
  }

  Future<void> _onPickWard() async {
    final province = _controller.province;
    if (province.isEmpty) {
      return showAppError(context, 'Chọn tỉnh / thành phố trước.');
    }
    final message = await _controller.loadDivisions();
    if (!mounted) return;
    if (message.isNotEmpty) return showAppError(context, message);
    final value = await showFormPickSheet(
      context,
      title: 'Phường / Xã · $province',
      items: _controller.wardNames,
      hint: 'Tìm phường, xã',
    );
    if (value != null) _controller.setWard(value);
  }

  Future<void> _onPin() async {
    final point = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => ContractorPinPage(
          repo: widget.repo,
          initial: _controller.pinStart,
          query: _controller.preview,
          location: widget.location,
          tileUrl: widget.tileUrl,
        ),
      ),
    );
    if (point == null || !mounted) return;
    _controller.setPin(point);
    showAppSuccess(context, 'Đã ghim vị trí công trình.');
  }

  Future<void> _onAddPhotos() async {
    if (!_controller.canAddPhotos) {
      return showAppError(context, 'Dự án tối đa $ntMaxProjectPhotos ảnh.');
    }
    // iPhone (web): ô nhập còn con trỏ thì Safari hiện vòng kính lúp xám đè lên bảng chọn ảnh (góp ý 30/12/2026)
    FocusScope.of(context).unfocus();
    final List<Uint8List> picked;
    try {
      picked = await widget.pickPhotos(_controller.room);
    } on Exception {
      if (mounted) showAppError(context, 'Không mở được thư viện ảnh.');
      return;
    }
    if (!mounted) return;
    final message = _controller.addPhotos(picked);
    if (message.isNotEmpty) showAppError(context, message);
  }

  Future<void> _onSave() async {
    FocusScope.of(context).unfocus();
    final result = await _controller.save();
    if (!mounted) return;
    if (result == null) {
      // Lỗi máy chủ hiện cả trên nút lưu; ô báo đỏ có thể khuất khỏi màn hình.
      if (_controller.error.isNotEmpty) {
        showAppError(context, _controller.error);
      } else if (_controller.hasFieldErrors) {
        showAppError(context, 'Kiểm tra lại các ô báo đỏ.');
      }
      return;
    }
    if (result.photosFailed) {
      showAppError(context, result.message);
    } else {
      showAppSuccess(context, result.message);
    }
    Navigator.pop(context, result.project);
  }

  Future<void> _onLeave() async {
    if (_controller.isBusy) return;
    final leave =
        !_controller.isDirty ||
        await showAppConfirmDialog(
          context,
          title: 'Thoát khi chưa lưu?',
          message: 'Thông tin vừa nhập sẽ mất.',
          confirmLabel: 'Thoát',
        );
    if (leave && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final c = _controller;
      return PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_onLeave());
        },
        child: AppPage(
          title: c.isEditing ? 'Sửa dự án' : 'Đăng tải dự án mới',
          sheet: true,
          bottom: FormSaveBar(controller: c, onSave: _onSave),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s4),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s5,
              children: [
                AppTextField(
                  label: 'Tên dự án *',
                  controller: _name,
                  placeholder: 'Vd: Nhà phố anh Hưng',
                  error: c.nameError,
                  enabled: !c.isBusy,
                  onChanged: c.setName,
                ),
                FormAddress(
                  controller: c,
                  street: _street,
                  onPickProvince: _onPickProvince,
                  onPickWard: _onPickWard,
                  onPin: _onPin,
                ),
                FormDetails(controller: c),
                FormPhotos(controller: c, onAdd: _onAddPhotos),
              ],
            ),
          ),
        ),
      );
    },
  );
}
