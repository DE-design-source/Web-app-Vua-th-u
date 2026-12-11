import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_account_controller.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/account_unsaved_guard.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Hồ sơ công ty: tên, khu vực, số năm kinh nghiệm, nhận làm. Lưu xong trả về true.
class ContractorProfilePage extends StatefulWidget {
  const ContractorProfilePage({
    super.key,
    required this.repo,
    this.settings = const DeviceContractorSettingsStore(),
  });

  final ContractorRepository repo;
  final ContractorSettingsStore settings;

  @override
  State<ContractorProfilePage> createState() => _ContractorProfilePageState();
}

class _ContractorProfilePageState extends State<ContractorProfilePage> {
  late final ContractorAccountController _controller =
      ContractorAccountController(widget.repo, widget.settings);
  final TextEditingController _company = TextEditingController();
  final TextEditingController _regions = TextEditingController();
  final TextEditingController _years = TextEditingController();
  Set<String> _specialties = {};
  NtProfile? _filled;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onLoaded);
    for (final c in [_company, _regions, _years]) {
      c.addListener(_onEdited);
    }
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _company.dispose();
    _regions.dispose();
    _years.dispose();
    super.dispose();
  }

  void _onEdited() => setState(() {});

  void _onLoaded() {
    final p = _controller.profile;
    if (p == null || _filled != null) return;
    _filled = p;
    _company.text = p.company;
    _regions.text = p.regions;
    _years.text = p.years > 0 ? '${p.years}' : '';
    setState(() => _specialties = {...p.specialties});
  }

  bool get _dirty {
    final p = _filled;
    if (p == null) return false;
    return _company.text.trim() != p.company ||
        _regions.text.trim() != p.regions ||
        _years.text.trim() != (p.years > 0 ? '${p.years}' : '') ||
        !_specialties.containsAll(p.specialties) ||
        _specialties.length != p.specialties.toSet().length;
  }

  void _onToggle(String value) => setState(
    () => _specialties.contains(value)
        ? _specialties.remove(value)
        : _specialties.add(value),
  );

  Future<void> _onSave() async {
    final result = await _controller.saveProfile(
      company: _company.text,
      specialties: [
        for (final s in ntSpecialties)
          if (_specialties.contains(s)) s,
        for (final s in _specialties)
          if (!ntSpecialties.contains(s)) s,
      ],
      regions: _regions.text,
      years: _years.text,
    );
    if (!mounted) return;
    setState(() => _error = result.ok ? '' : result.message);
    if (!result.ok) return;
    _filled = _controller.profile;
    showAppSnackBar(context, result.message);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final controller = _controller;
      final loaded = _filled != null;
      return AccountUnsavedGuard(
        dirty: _dirty && !controller.isSaving,
        child: AppPage(
          title: 'Hồ sơ công ty',
          bottom: loaded
              ? AppButton(
                  label: 'Lưu hồ sơ công ty',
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
                    if (_error.isNotEmpty) ...[
                      AppAlert(_error, tone: AppStatusTone.bad),
                      const SizedBox(height: AppSpace.s4),
                    ],
                    AppTextField(
                      label: 'Tên công ty',
                      controller: _company,
                      placeholder: 'Công ty TNHH Xây dựng ...',
                      hint: 'In trên ảnh nhật ký và hồ sơ năng lực.',
                    ),
                    const SizedBox(height: AppSpace.s4),
                    AppTextField(
                      label: 'Khu vực hoạt động',
                      controller: _regions,
                      placeholder: 'TP.HCM · Bình Dương',
                    ),
                    const SizedBox(height: AppSpace.s4),
                    AppTextField(
                      label: 'Số năm kinh nghiệm',
                      controller: _years,
                      keyboardType: TextInputType.number,
                      digitsOnly: true,
                      maxLength: 2,
                    ),
                    const SizedBox(height: AppSpace.s4),
                    const AppText(
                      'Nhận làm',
                      size: AppTextSize.small,
                      tone: AppTone.muted,
                      strong: true,
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Wrap(
                      spacing: AppSpace.s2,
                      runSpacing: AppSpace.s2,
                      children: [
                        for (final s in ntSpecialties)
                          AppFilterChip(
                            label: s,
                            selected: _specialties.contains(s),
                            onTap: () => _onToggle(s),
                          ),
                      ],
                    ),
                  ],
                ),
        ),
      );
    },
  );
}
