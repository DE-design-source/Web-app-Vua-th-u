import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/request_id.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_project_input.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';

/// Tự nhận dự án của nhật ký theo chỗ chụp (góp ý 31/12/2026: nhà thầu không phải chọn dự án): dự án gần nhất
/// trong [ntMatchMeters]; không có thì tạo dự án mới theo địa chỉ chỗ chụp lúc tải lên.
mixin NtCaptureProject {
  ContractorRepository get projectRepository;
  List<NtShot> get shots;
  DevicePosition? get position;
  String get address;
  bool get needsProject;
  set error(String value);
  void selectProject(NtProject value);
  void notifyProject();

  /// Đang tải danh sách dự án để so vị trí: nút Tải lên quay, không bấm chồng.
  bool loadingProjects = false;

  /// Không dự án nào trong 200 m: tải lên thì tạo dự án mới.
  bool newProject = false;

  late final String _newProjectRequest = newRequestId();

  /// Danh sách dự án cho nút "Chỉnh sửa" (nhà thầu muốn đổi dự án đã tự nhận); lỗi thì báo ở error, trả về null.
  Future<List<NtProject>?> loadProjects() async {
    loadingProjects = true;
    notifyProject();
    try {
      return await projectRepository.projects();
    } on ApiException catch (e) {
      error = e.message;
      return null;
    } finally {
      loadingProjects = false;
      notifyProject();
    }
  }

  /// Tìm dự án khớp chỗ chụp; lỗi mạng thì báo ở error, lần Tải lên sau thử lại.
  Future<void> matchProject() async {
    if (!needsProject || newProject || loadingProjects) return;
    loadingProjects = true;
    notifyProject();
    try {
      final projects = await projectRepository.projects();
      final (:lat, :lng) = ntShotPlace(shots, position);
      final match = ntNearestProject(projects, lat, lng);
      if (match != null) {
        selectProject(match);
      } else {
        newProject = true;
      }
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      loadingProjects = false;
      notifyProject();
    }
  }

  /// Tạo dự án mới ở chỗ chụp; gửi lại sau lỗi mạng (cùng request_id) không tạo trùng.
  Future<int> createProjectHere() async {
    final (:lat, :lng) = ntShotPlace(shots, position);
    final takenAt = shots.isEmpty ? DateTime.now() : shots.first.takenAt;
    final place = ntShotAddress(shots, address).trim();
    final saved = await projectRepository.createProject(
      NtProjectInput(
        name: ntNewProjectName(place, takenAt),
        address: place,
        lat: lat,
        lng: lng,
        requestId: _newProjectRequest,
      ),
    );
    newProject = false;
    selectProject(saved.value);
    return saved.value.id;
  }
}
