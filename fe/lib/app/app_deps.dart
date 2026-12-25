import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/device/push_tap.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/session/app_usage_reporter.dart';
import 'package:buildmap/core/session/app_usage_repository.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/storage/capture_settings_store.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/core/storage/install_id_store.dart';
import 'package:buildmap/core/storage/owned_pending_media_store.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/core/storage/session_cache_store.dart';
import 'package:buildmap/core/storage/session_store.dart';
import 'package:buildmap/features/account/account_repository.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:buildmap/features/auth/auth_repository.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/dossier/capture_outbox.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:buildmap/features/feedback/feedback_repository.dart';
import 'package:buildmap/features/income/income_repository.dart';
import 'package:buildmap/features/site/site_repository.dart';
import 'package:buildmap/features/support/support_repository.dart';
import 'package:flutter/foundation.dart';

/// Nơi duy nhất nối phụ thuộc của app.
class AppDeps {
  AppDeps({
    ApiClient? api,
    SessionStore store = const DeviceSessionStore(),
    this.location = const DeviceLocationService(),
    this.contractorSettings = const DeviceContractorSettingsStore(),
    this.gallery = const DeviceGallerySaver(),
    this.captureSettings = const DeviceCaptureSettingsStore(),
    PendingMediaStore? pendingMedia,
    SessionCacheStore? sessionCache,
    this.ntAutoCapture = true,
    this.guestAutoCapture = true,
    this.ctvAutoCapture = true,
    this.openUrl = openExternalUrl,
    this.openSite,
    InstallIdStore? installId,
    PushTokenSource pushTokens = const NoPushTokenSource(),
    this.pushTaps = const NoPushTapSource(),
  }) : api = api ?? ApiClient(baseUrl: Env.apiBaseUrl) {
    if (openSite != null) {
      guestAutoCapture = false;
      ctvAutoCapture = false;
      ntAutoCapture = false;
    }
    session = SessionController(
      api: this.api,
      repository: SessionRepository(
        this.api,
        cache: sessionCache ?? MemorySessionCacheStore(),
      ),
      store: store,
      onLeave: (userId) => _forgetPending(userId),
    );
    usage = installId == null
        ? null
        : AppUsageReporter(
            repository: ApiAppUsageRepository(this.api),
            store: installId,
            pushTokens: pushTokens,
          );
    this.pendingMedia = OwnedPendingMediaStore(
      pendingMedia ?? MemoryPendingMediaStore(),
      owner: () => pendingMediaOwnerOf(session.me?.user.id),
    );
  }

  /// Tự đăng xuất, xoá tài khoản: bỏ ảnh chờ của người đó (hộp hỏi đã báo sẽ mất).
  Future<void> _forgetPending(int userId) async {
    try {
      await pendingMedia.removeOwnedBy(pendingMediaOwnerOf(userId));
    } on PendingMediaException {
      // Kho trên máy lỗi: ảnh còn lại vẫn chỉ hiện cho đúng người chụp, không chặn đăng xuất.
      return;
    }
  }

  final ApiClient api;

  /// Thông báo đẩy được bấm (vd "support:12" mở câu hỏi hỗ trợ 12); test không có.
  final PushTapSource pushTaps;
  final LocationService location;
  final ContractorSettingsStore contractorSettings;
  final GallerySaver gallery;

  /// Mở link bằng trình duyệt / app ngoài (trang quy hoạch, Google Maps); false khi không mở được.
  final Future<bool> Function(Uri uri) openUrl;

  /// Lưới căn khung, lưu ảnh vào máy ở màn chụp CTV và khách.
  final CaptureSettingsStore captureSettings;

  /// Ảnh, video chưa tải lên, giữ tới khi tải xong hoặc người dùng bỏ; [main] truyền kho trên máy,
  /// mặc định giữ trong bộ nhớ (test không ghi xuống đĩa). Mỗi mục ghi kèm người chụp:
  /// chỉ người đó (hoặc người vừa đăng nhập, với ảnh của khách) thấy lại.
  late final OwnedPendingMediaStore pendingMedia;

  /// Nhà thầu: còn tự mở máy ảnh lần đầu vào app không (1 lần, chỉ khi mở app đã sẵn phiên đăng nhập).
  bool ntAutoCapture;

  /// Khách: còn tự mở máy ảnh không; chỉ lần mở app đầu tiên, đã đăng nhập thì thôi.
  /// Web và Android như nhau (góp ý 06/12/2026: khách cũng tự mở máy ảnh khi vào).
  bool guestAutoCapture;

  /// CTV mở app (web và Android) với phiên sẵn có: tự mở máy ảnh 1 lần, giống nhà thầu (góp ý 05-06/12/2026).
  bool ctvAutoCapture;

  /// Link chung web và app `/app/?site=<id>` (web `/ban-do/<id>` mở trên điện thoại):
  /// mở trang công trình đó 1 lần khi vào app, không tự mở máy ảnh.
  int? openSite;

  /// Nhà thầu bấm tab ở màn chụp mở từ trong dự án: khung tab chuyển sang tab này.
  final ValueNotifier<int?> ntTab = ValueNotifier<int?>(null);

  /// Bấm tab ở màn chụp sau khi khung tab đã đổi (khách vừa đăng nhập, hết phiên): khung mới chuyển sang tab này.
  final ValueNotifier<int?> homeTab = ValueNotifier<int?>(null);

  /// Tăng khi khung khách đã bị thay mà vẫn tạo hồ sơ (khách đăng nhập lúc gửi ảnh).
  final ValueNotifier<int> dossiersChanged = ValueNotifier<int>(0);
  late final SessionController session;

  /// Báo máy chủ lần mở app, thời gian dùng; null khi không truyền kho mã máy
  /// ([main] truyền kho trên máy, test mặc định không gửi gì).
  late final AppUsageReporter? usage;

  late final AuthRepository auth = ApiAuthRepository(api);
  late final DossierRepository dossiers = ApiDossierRepository(api);

  /// Hồ sơ bấm Xong lúc mất mạng, chờ tự gửi khi có mạng (khung CTV chạy).
  late final CaptureOutbox outbox = CaptureOutbox(
    store: pendingMedia,
    repository: dossiers,
    location: location,
    onSent: () => dossiersChanged.value++,
  );
  late final SiteRepository sites = ApiSiteRepository(api);
  late final IncomeRepository income = ApiIncomeRepository(api);
  late final AccountRepository account = ApiAccountRepository(api);
  late final FeedbackRepository feedback = ApiFeedbackRepository(api);
  late final ContractorRepository contractor = ApiContractorRepository(api);
  late final AppraisalRepository appraisal = ApiAppraisalRepository(api);
  late final SupportRepository support = ApiSupportRepository(api);
}
