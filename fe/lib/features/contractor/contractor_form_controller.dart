import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

/// Dự án tối đa 20 ảnh (ảnh bìa là ảnh đầu tiên).
const int ntMaxProjectPhotos = 20;

enum NtFormBusy { none, saving, uploading }

/// Form tạo / sửa dự án (app cũ: ProjectForm trong nt_form.dart).
class ContractorFormController extends ChangeNotifier {
  ContractorFormController(
    this._repo, {
    this.project,
    int? existingPhotos,
    DateTime? now,
  }) : _existing = existingPhotos,
       _nowYear = toVietnam(now ?? DateTime.now()).year {
    final p = project;
    name = p?.name ?? '';
    street = p?.street ?? '';
    province = p?.province ?? '';
    ward = p?.ward ?? '';
    kind = p?.kind ?? '';
    status = p?.status ?? NtStatus.dangThiCong;
    progress = p?.progress ?? 0;
    final done = p?.finishedOn;
    year = done == null ? _nowYear : toVietnam(done).year;
    _initialYear = year;
  }

  final ContractorRepository _repo;
  final NtProject? project;
  final int _nowYear;
  late final int _initialYear;
  int? _existing;
  List<NtDivision>? _divisions;
  bool _disposed = false;

  String name = '';
  String street = '';
  String province = '';
  String ward = '';
  String kind = '';
  NtStatus status = NtStatus.dangThiCong;
  int year = 0;
  int progress = 0;

  /// Ghim tay trên bản đồ; null thì máy chủ tra theo địa chỉ.
  LatLng? pin;
  final List<Uint8List> photos = [];
  NtFormBusy busy = NtFormBusy.none;
  String error = '';
  String? nameError;
  String? provinceError;
  String? wardError;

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

  String get preview =>
      [street.trim(), ward, province].where((s) => s.isNotEmpty).join(', ');

  /// Điểm mở bản đồ ghim: ghim mới, không có thì vị trí đã lưu.
  LatLng? get pinStart => switch ((project?.lat, project?.lng)) {
    _ when pin != null => pin,
    (final double lat, final double lng) => LatLng(lat, lng),
    _ => null,
  };

  bool get isDirty {
    final p = project;
    return name.trim() != (p?.name ?? '') ||
        street.trim() != (p?.street ?? '') ||
        province != (p?.province ?? '') ||
        ward != (p?.ward ?? '') ||
        kind != (p?.kind ?? '') ||
        status != (p?.status ?? NtStatus.dangThiCong) ||
        (status == NtStatus.hoanThanh && year != _initialYear) ||
        progress != (p?.progress ?? 0) ||
        pin != null ||
        photos.isNotEmpty;
  }

  List<String> get provinceNames => [
    for (final d in _divisions ?? const <NtDivision>[]) d.name,
  ];

  List<String> get wardNames => [
    for (final d in _divisions ?? const <NtDivision>[])
      if (d.name == province) ...d.wards,
  ];

  /// Tải sẵn danh sách tỉnh / phường và số ảnh đã có của dự án đang sửa.
  Future<void> start() async {
    await loadDivisions();
    final p = project;
    if (p == null || _existing != null) return;
    try {
      _existing = (await _repo.project(p.id)).photos.length;
      _notify();
    } on ApiException {
      _existing = null; // không đếm được: máy chủ vẫn chặn quá 20 ảnh
    }
  }

  /// '' khi đã có danh sách; lỗi thì trả câu báo (lần sau tải lại).
  Future<String> loadDivisions() async {
    if (_divisions != null) return '';
    try {
      _divisions = await _repo.divisions();
      return '';
    } on ApiException catch (e) {
      return e.message;
    }
  }

  void setName(String value) => _set(() {
    name = value;
    if (value.trim().isNotEmpty) nameError = null;
  });

  void setStreet(String value) => _set(() => street = value);
  void setStatus(NtStatus value) => _set(() => status = value);
  void setYear(int value) => _set(() => year = value);
  void setProgress(int value) => _set(() => progress = value.clamp(0, 100));
  void setPin(LatLng value) => _set(() => pin = value);
  void removePhoto(int index) => _set(() => photos.removeAt(index));

  void setProvince(String value) {
    if (value == province) return;
    _set(() {
      province = value;
      ward = '';
      pin = null;
      provinceError = null;
    });
  }

  void setWard(String value) {
    if (value == ward) return;
    _set(() {
      ward = value;
      pin = null;
      wardError = null;
    });
  }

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

  /// Lưu dự án rồi tải ảnh; null khi lưu lỗi (xem [error]).
  Future<({NtProject project, String message})?> save() async {
    if (isBusy) return null;
    error = '';
    nameError = name.trim().isEmpty ? 'Cần tên dự án.' : null;
    provinceError = province.isEmpty ? 'Cần tỉnh / thành phố.' : null;
    wardError = ward.isEmpty ? 'Cần phường / xã.' : null;
    if (nameError != null || provinceError != null || wardError != null) {
      _notify();
      return null;
    }
    _set(() => busy = NtFormBusy.saving);
    final p = project;
    final input = NtProjectInput(
      name: name.trim(),
      province: province,
      ward: ward,
      street: street.trim(),
      kind: kind,
      status: status,
      finishedYear: status == NtStatus.hoanThanh ? year : null,
      progress: p != null && status == NtStatus.dangThiCong ? progress : null,
      lat: pin?.latitude,
      lng: pin?.longitude,
    );
    final NtSaved<NtProject> saved;
    try {
      saved = p == null
          ? await _repo.createProject(input)
          : await _repo.updateProject(p.id, input);
    } on ApiException catch (e) {
      _set(() {
        error = e.message;
        busy = NtFormBusy.none;
      });
      return null;
    }
    var message = saved.message.isEmpty ? 'Đã lưu dự án.' : saved.message;
    if (photos.isNotEmpty) {
      _set(() => busy = NtFormBusy.uploading);
      try {
        final files = [
          for (final (i, bytes) in photos.indexed)
            UploadFile(name: 'du-an-${i + 1}.jpg', bytes: bytes),
        ];
        final up = await _repo.addProjectPhotos(saved.value.id, files);
        message = '$message ${up.message}'.trim();
      } on ApiException catch (e) {
        message =
            'Đã lưu dự án nhưng chưa tải được ảnh: ${e.message} '
            'Mở dự án để thêm ảnh lại.';
      }
    }
    _set(() => busy = NtFormBusy.none);
    return (project: saved.value, message: message);
  }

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
