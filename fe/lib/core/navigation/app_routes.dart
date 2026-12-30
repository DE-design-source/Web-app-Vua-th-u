/// Tên route dùng chung; trang được dựng trong `lib/app/app_router.dart`.
abstract final class AppRoutes {
  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String registerRole = '/register-role';
  static const String registerContractor = '/register-contractor';
  static const String registerPersonal = '/register-personal';
  static const String capture = '/capture';
  static const String bank = '/account/bank';
  static const String income = '/income';
  static const String account = '/account';
  static const String guestSettings = '/guest-settings';

  static String dossier(int id) => '/dossiers/$id';
  static String captureFor(int dossierId) => '/dossiers/$dossierId/capture';
  static String payout(int id) => '/payouts/$id';

  /// Thẩm định công trình: chỉ CTV được admin bật cờ thẩm định viên.
  static const String appraisals = '/appraisals';
  static String appraisal(int id) => '/appraisals/$id';
  static String appraisalCapture(int id) => '/appraisals/$id/capture';

  /// Quét công trình quanh vị trí đang đứng của thẩm định viên.
  static const String appraisalsNearby = '/appraisals/nearby';

  /// Chi tiết công trình công khai (khách xem được, không cần đăng nhập).
  static String publicSite(int id) => '/public-sites/$id';

  /// Chat hỗ trợ (CTV và nhà thầu): danh sách, hỏi mới, một câu hỏi.
  static const String support = '/support';
  static const String supportNew = '/support/new';
  static String supportThread(int id) => '/support/threads/$id';

  /// Hỏi mới đã biết chủ đề (bỏ bước chọn chủ đề), vd "Hỏi về chuyển tiền".
  static String supportAsk(String topic, {int? houseId}) => Uri(
    path: supportNew,
    queryParameters: {'topic': topic, 'house': ?houseId?.toString()},
  ).toString();

  // Nhà thầu.
  static const String ntProjectNew = '/nt/projects/new';
  static const String ntCapture = '/nt/capture';
  static const String ntAccount = '/nt/account';
  static const String ntProfile = '/nt/profile';
  static const String ntLogo = '/nt/logo';
  static const String ntPin = '/nt/pin';

  static String ntProject(int id) => '/nt/projects/$id';
  static String ntSite(int id) => '/nt/sites/$id';

  /// Chụp nhật ký cho công trình Vua Thầu ghi nhận: chỉ nhận thành dự án khi gửi nhật ký.
  static String ntCaptureForSite(int siteId) => '/nt/sites/$siteId/capture';
  static String ntProjectEdit(int id) => '/nt/projects/$id/edit';
  static String ntCaptureFor(int projectId) =>
      '/nt/projects/$projectId/capture';
  static String ntReport(int projectId, int logId) =>
      '/nt/projects/$projectId/logs/$logId/report';
}
