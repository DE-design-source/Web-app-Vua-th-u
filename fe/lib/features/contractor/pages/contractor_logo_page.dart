import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/company_name.dart';
import 'package:buildmap/features/contractor/contractor_logo_controller.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/account_logo_card.dart';
import 'package:buildmap/features/contractor/widgets/account_logo_preview.dart';
import 'package:buildmap/features/contractor/widgets/account_logo_size_card.dart';
import 'package:buildmap/features/contractor/widgets/account_outcome.dart';
import 'package:buildmap/features/contractor/widgets/account_unsaved_guard.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Cạnh dài tối đa của logo chọn từ thư viện.
const double logoMaxSide = 1024;

/// Chọn một ảnh logo; null khi người dùng huỷ.
typedef LogoPicker = Future<UploadFile?> Function();

/// Thu về cạnh dài 1024px (logo chỉ in nhỏ trên ảnh); không đặt imageQuality để logo PNG giữ nền trong suốt.
Future<UploadFile?> pickLogoFromGallery() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: logoMaxSide,
    maxHeight: logoMaxSide,
  );
  if (file == null) return null;
  return UploadFile(name: file.name, bytes: await file.readAsBytes());
}

/// "Logo trên ảnh": logo công ty hoặc tên thương hiệu in trên ảnh nhật ký.
class ContractorLogoPage extends StatefulWidget {
  const ContractorLogoPage({
    super.key,
    required this.repo,
    this.pick = pickLogoFromGallery,
  });

  final ContractorRepository repo;
  final LogoPicker pick;

  @override
  State<ContractorLogoPage> createState() => _ContractorLogoPageState();
}

class _ContractorLogoPageState extends State<ContractorLogoPage> {
  late final ContractorLogoController _controller = ContractorLogoController(
    widget.repo,
  );
  final TextEditingController _brand = TextEditingController();
  bool _filled = false;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onLoaded);
    _brand.addListener(_onEdited);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _brand.dispose();
    super.dispose();
  }

  void _onEdited() => setState(() {});

  void _onLoaded() {
    final p = _controller.profile;
    if (p == null || _filled) return;
    _filled = true;
    _brand.text = p.brand;
  }

  bool get _dirty {
    final p = _controller.profile;
    if (p == null || !_filled) return false;
    return _brand.text.trim() != p.brand ||
        _controller.size != p.logoSize ||
        _controller.badge != p.showBadge;
  }

  String get _shownBrand {
    final b = _brand.text.trim();
    return b.isNotEmpty ? b : displayCompanyName(_controller.company);
  }

  Future<void> _onPick() async {
    if (_picking || _controller.isUploading) return;
    setState(() => _picking = true);
    final UploadFile? file;
    try {
      file = await widget.pick();
    } on Exception {
      if (mounted) showAppError(context, 'Không mở được thư viện ảnh.');
      return;
    } finally {
      if (mounted) setState(() => _picking = false);
    }
    if (file == null || !mounted) return;
    final result = await _controller.uploadLogo(file);
    if (mounted) showAccountOutcome(context, result, done: 'Đã tải logo lên.');
  }

  Future<void> _onRemove() async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'Bỏ logo?',
      message: 'Ảnh chụp sau sẽ in tên thương hiệu dạng chữ.',
      confirmLabel: 'Bỏ logo',
    );
    if (!ok) return;
    final result = await _controller.deleteLogo();
    if (mounted) showAccountOutcome(context, result, done: 'Đã bỏ logo.');
  }

  Future<void> _onSave() async {
    final result = await _controller.save(_brand.text);
    if (!mounted) return;
    showAccountOutcome(context, result, done: 'Đã lưu logo trên ảnh.');
    if (result.ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final controller = _controller;
      final loaded = _filled;
      return AccountUnsavedGuard(
        dirty: _dirty && !controller.isSaving,
        child: AppPage(
          title: 'Logo trên ảnh',
          bottom: loaded
              ? AppButton(
                  label: controller.isSaving ? 'Đang lưu…' : 'Lưu thay đổi',
                  loading: controller.isSaving,
                  onPressed: controller.isSaving ? null : _onSave,
                )
              : null,
          body: !loaded
              ? (controller.error.isNotEmpty && !controller.isLoading
                    ? AppEmptyState.error(
                        controller.error,
                        onRetry: controller.load,
                      )
                    : const AppLoading())
              : ListView(
                  padding: const EdgeInsets.all(AppSpace.s4),
                  children: [
                    const AppSectionHeader('XEM TRƯỚC', small: true),
                    const SizedBox(height: AppSpace.s2),
                    AccountLogoPreview(
                      brand: _shownBrand,
                      logo: controller.logo,
                      size: controller.size,
                      badge: controller.badge,
                    ),
                    const SizedBox(height: AppSpace.s3),
                    AccountLogoCard(
                      brand: _brand,
                      shownBrand: _shownBrand,
                      company: controller.company,
                      logo: controller.logo,
                      hasLogo: controller.hasLogo,
                      isUploading: controller.isUploading || _picking,
                      onPick: _onPick,
                      onRemove: _onRemove,
                    ),
                    const SizedBox(height: AppSpace.s3),
                    AccountLogoSizeCard(
                      size: controller.size,
                      sizeLabel: controller.sizeLabel,
                      badge: controller.badge,
                      onSize: controller.setSize,
                      onBadge: controller.setBadge,
                    ),
                  ],
                ),
        ),
      );
    },
  );
}
