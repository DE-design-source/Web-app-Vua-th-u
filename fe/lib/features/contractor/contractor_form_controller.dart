import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/core/utils/request_id.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_form_address.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';

/// Dự án tối đa 20 ảnh (ảnh bìa là ảnh đầu tiên).
const int ntMaxProjectPhotos = 20;

enum NtFormBusy { none, saving, uploading }

/// Form tạo / sửa dự án (app cũ: ProjectForm trong nt_form.dart).
class ContractorFormController extends ChangeNotifier with NtFormAddress {
  ContractorFormController(
    this.repo, {
    this.project,
    int? existingPhotos,
    DateTime? now,
  }) : _existing = existingPhotos,
       _nowYear = toVietnam(now ?? DateTime.now()).year {
    final p = project;
    name = p?.name ?? '';
    kind = p?.kind ?? '';
    status = p?.status ?? NtStatus.dangThiCong;
    progress = p?.progress ?? 0;
    final done = p?.finishedOn;
    year = done == null ? _nowYear : toVietnam(done).year;
    _initialYear = year;
  }

  @override
  final ContractorRepository repo;
  @override
  final NtProject? project;
  final int _nowYear;
  late final int _initialYear;
  int? _existing;

  /// Mã của lần tạo dự án từ form này: bấm Lưu lại sau lỗi (máy chủ có thể đã tạo) không ra dự án thứ hai.
  final String requestId = newRequestId();
  bool _disposed = false;

  String name = '';
  String kind = '';
  NtStatus status = NtStatus.dangThiCong;
  int year = 0;
  int progress = 0;

  final List<Uint8List> photos = [];
  NtFormBusy busy = NtFormBusy.none;
  String error = '';
  String? nameError;

  bool get isEditing => project != null;
  bool get isBusy => busy != NtFormBusy.none;

  /// Số ảnh đã có trên máy chủ (sửa dự án).
  int get existingPhotos => _existing ?? 0;
  int get room => ntMaxProjectPhotos - existingPhotos - photos.length;
  bool get canAddPhotos => room > 0;

  List<int> get years => [
    for (var y = _nowYear; y >= _nowYear - 15; y--) y,
    if (year < _nowYear - 15) year,
  ];

  bool get isDirty {
    final p = project;
    return name.trim() != (p?.name ?? '') ||
        addressChanged ||
        kind != (p?.kind ?? '') ||
        status != (p?.status ?? NtStatus.dangThiCong) ||
        (status == NtStatus.hoanThanh && year != _initialYear) ||
        progress != (p?.progress ?? 0) ||
        pin != null ||
        photos.isNotEmpty;
  }

  /// Tải sẵn danh sách tỉnh / phường và số ảnh đã có của dự án đang sửa.
  Future<void> start() async {
    await loadDivisions();
    final p = project;
    if (p == null || _existing != null) return;
    try {
      _existing = (await repo.project(p.id)).photos.length;
      _notify();
    } on ApiException {
      _existing = null; // không đếm được: máy chủ vẫn chặn quá 20 ảnh
    }
  }

  void setName(String value) => _set(() {
    name = value;
    if (value.trim().isNotEmpty) nameError = null;
  });

  void setStatus(NtStatus value) => _set(() => status = value);
  void setYear(int value) => _set(() => year = value);
  void setProgress(int value) => _set(() => progress = value.clamp(0, 100));
  void removePhoto(int index) => _set(() => photos.removeAt(index));

  /// Bấm lại loại đang chọn thì bỏ chọn.
  void toggleKind(String value) =>
      _set(() => kind = kind == value ? '' : value);

  /// Thêm ảnh trong giới hạn; trả câu báo khi bị cắt bớt ('' nếu đủ chỗ).
  String addPhotos(List<Uint8List> picked) {
    final free = room;
    if (free <= 0) return 'Dự án tối đa $ntMaxProjectPhotos ảnh.';
    if (picked.isEmpty) return '';
    _set(() => photos.addAll(picked.take(free)));
    return picked.length > free
        ? 'Chỉ thêm được $free ảnh nữa (tối đa $ntMaxProjectPhotos).'
        : '';
  }

  /// Dự án đã xong mà không đổi năm thì không gửi: máy chủ ghi lại ngày hoàn thành mỗi lần nhận năm.
  int? get _yearToSend =>
      status == NtStatus.hoanThanh &&
          (!(project?.isDone ?? false) || year != _initialYear)
      ? year
      : null;

  /// Có ô đang báo đỏ (tên, tỉnh, phường).
  bool get hasFieldErrors =>
      nameError != null || provinceError != null || wardError != null;

  /// Lưu dự án rồi tải ảnh; null khi lưu lỗi (xem [error], [hasFieldErrors]).
  /// [photosFailed]: dự án đã lưu nhưng ảnh chưa tải được.
  Future<({NtProject project, String message, bool photosFailed})?>
  save() async {
    if (isBusy) return null;
    error = '';
    nameError = name.trim().isEmpty ? 'Cần tên dự án.' : null;
    final addressOk = checkAddress();
    if (nameError != null || !addressOk) {
      _notify();
      return null;
    }
    _set(() => busy = NtFormBusy.saving);
    final p = project;
    final input = NtProjectInput(
      name: name.trim(),
      address: keepsAddress ? p?.address ?? '' : '',
      province: keepsAddress ? '' : province,
      ward: keepsAddress ? '' : ward,
      street: keepsAddress ? '' : street.trim(),
      kind: kind,
      status: status,
      finishedYear: _yearToSend,
      progress: p != null && status == NtStatus.dangThiCong ? progress : null,
      lat: pinToSend?.latitude,
      lng: pinToSend?.longitude,
      requestId: p == null ? requestId : '',
    );
    final NtSaved<NtProject> saved;
    try {
      saved = p == null
          ? await repo.createProject(input)
          : await repo.updateProject(p.id, input);
    } on ApiException catch (e) {
      _set(() {
        error = e.message;
        busy = NtFormBusy.none;
      });
      return null;
    }
    var message = saved.message.isEmpty ? 'Đã lưu dự án.' : saved.message;
    var photosFailed = false;
    if (photos.isNotEmpty) {
      _set(() => busy = NtFormBusy.uploading);
      try {
        final files = [
          for (final (i, bytes) in photos.indexed)
            UploadFile(name: 'du-an-${i + 1}.jpg', bytes: bytes),
        ];
        final up = await repo.addProjectPhotos(saved.value.id, files);
        message = '$message ${up.message}'.trim();
      } on ApiException catch (e) {
        photosFailed = true;
        message =
            'Đã lưu dự án nhưng chưa tải được ảnh: ${e.message} '
            'Mở dự án để thêm ảnh lại.';
      }
    }
    _set(() => busy = NtFormBusy.none);
    return (project: saved.value, message: message, photosFailed: photosFailed);
  }

  @override
  void update(VoidCallback change) => _set(change);

  void _set(VoidCallback change) {
    change();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
