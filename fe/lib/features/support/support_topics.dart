import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/support/support_model.dart';

/// Một chủ đề hỏi: [key] là mã gửi máy chủ.
class SupportTopic {
  const SupportTopic(this.key, this.title, this.subtitle);

  final String key;
  final String title;
  final String subtitle;
}

/// Chủ đề "Tiền, chuyển khoản": kế toán trả lời.
const String supportMoneyTopic = 'tien';

/// Chủ đề "Một hồ sơ": chọn hồ sơ ở bước 2.
const String supportHouseTopic = 'ho_so';

/// Chủ đề "Xác minh tài khoản" của nhà thầu.
const String supportVerifyTopic = 'xac_minh';

/// Chủ đề của CTV (thiết kế luồng 2).
const List<SupportTopic> ctvSupportTopics = [
  SupportTopic(
    supportMoneyTopic,
    'Tiền, chuyển khoản',
    'Khi nào nhận, thiếu tiền, đổi tài khoản · kế toán trả lời',
  ),
  SupportTopic(
    supportHouseTopic,
    'Một hồ sơ',
    'Vì sao chưa duyệt, bị trả lại, bị từ chối',
  ),
  SupportTopic('cach_dung', 'Cách dùng app', 'Chụp ảnh, nộp hồ sơ, xem tiền'),
  SupportTopic(
    'loi_app',
    'App bị lỗi',
    'Không mở được, không chụp được, mất ảnh',
  ),
  SupportTopic('khac', 'Chuyện khác', 'Góp ý, hợp tác, thông tin cá nhân'),
];

/// Chủ đề của nhà thầu (thiết kế NT4).
const List<SupportTopic> contractorSupportTopics = [
  SupportTopic(
    supportVerifyTopic,
    'Xác minh tài khoản',
    'Bao giờ xong, cần gì',
  ),
  SupportTopic('logo', 'Logo trên ảnh', 'Đổi logo, tên công ty'),
  SupportTopic('kham_pha', 'Khám phá', 'Dự án chưa hiện, lượt xem'),
  SupportTopic(
    'cong_trinh',
    'Công trình Vua Thầu ghi nhận',
    'Nhận công trình, sai SĐT',
  ),
  SupportTopic('bao_cao', 'Báo cáo cho khách', 'Gửi Zalo, chia sẻ hồ sơ'),
  SupportTopic('khac', 'Câu hỏi khác', 'Chat với chuyên viên'),
];

/// Gợi ý điền sẵn ô nhập khi CTV hỏi mới.
const List<String> ctvSupportChips = [
  'Khi nào chuyển tiền',
  'Hồ sơ chưa duyệt',
  'Cách chụp ảnh',
];

SupportTopic? supportTopic(String key, {required bool contractor}) =>
    (contractor ? contractorSupportTopics : ctvSupportTopics)
        .where((t) => t.key == key)
        .firstOrNull;

/// Dòng tình trạng của một câu hỏi trong danh sách; rỗng khi không cần ghi.
String supportStatusText(SupportThread t, {required bool contractor}) {
  if (!t.isOpen) return contractor ? 'Xong' : 'Đã xong';
  final answered =
      t.lastSender == SupportSender.staff || t.lastSender == SupportSender.ai;
  if (contractor && answered) {
    final at = t.lastAt;
    final day = at == null ? '' : ' · ${formatDate(at).substring(0, 5)}';
    return 'Đã trả lời$day';
  }
  if (t.topic == supportMoneyTopic && t.lastSender == SupportSender.user) {
    return 'Đang chờ kế toán trả lời';
  }
  return '';
}

/// Đoạn cuối hiện dưới tiêu đề: tin của nhân viên, trợ lý ghi "Vua Thầu: " ở đầu.
String supportLastText(SupportThread t) =>
    t.lastSender == SupportSender.staff || t.lastSender == SupportSender.ai
    ? 'Vua Thầu: ${t.lastText}'
    : t.lastText;
