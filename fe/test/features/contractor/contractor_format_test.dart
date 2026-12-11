import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contractor_json.dart';

NtProject _project({
  String status = 'dang_thi_cong',
  String? lastLog = '2026-12-04T17:30:00+07:00',
  String? finishedOn,
}) => NtProject.fromJson(
  ntProjectJson(status: status, lastLog: lastLog, finishedOn: finishedOn),
);

/// 5/12/2026 9:00 giờ Việt Nam.
final DateTime _now = DateTime.utc(2026, 12, 5, 2);

void main() {
  test('số ngày thi công tính cả ngày bắt đầu', () {
    expect(daysOf(_project(), _now), 16);
  });

  test('dự án đã xong tính tới ngày hoàn thành, tối thiểu 1', () {
    expect(daysOf(_project(finishedOn: '2026-11-29T00:00:00Z'), _now), 10);
    expect(daysOf(_project(finishedOn: '2026-01-01T00:00:00Z'), _now), 1);
  });

  test('nhắc cập nhật nhật ký theo ngày Việt Nam', () {
    expect(
      freshness(_project(status: 'hoan_thanh'), _now).label,
      'Đã hoàn thành',
    );
    expect(freshness(_project(lastLog: null), _now), isA<NtFreshNoLog>());
    expect(freshness(_project(lastLog: null), _now).label, 'Chưa có nhật ký');
    expect(
      freshness(_project(lastLog: '2026-12-05T06:00:00+07:00'), _now).label,
      'Cập nhật hôm nay',
    );
    expect(freshness(_project(), _now).label, 'Cập nhật hôm qua');
    final stale = freshness(
      _project(lastLog: '2026-12-01T20:00:00+07:00'),
      _now,
    );
    expect(stale, isA<NtFreshStale>());
    expect(stale.label, 'Chưa cập nhật hôm nay · lần cuối 4 ngày trước');
  });

  test('nhãn tình trạng', () {
    expect(statusLabel(NtStatus.dangThiCong), 'Đang thi công');
    expect(statusLabel(NtStatus.hoanThanh), 'Hoàn thành');
    expect(ntStatusFilters.first, (null, 'Tất cả'));
  });

  test('chữ viết tắt tên công ty bỏ từ chung', () {
    expect(coInitials('Công ty TNHH Xây dựng Hùng Phát'), 'HP');
    expect(coInitials('Cty CP Thương mại và Dịch vụ An'), 'A');
    expect(coInitials('Công ty TNHH'), 'CT');
    expect(initials('  '), '?');
  });

  test('thời gian trước đây cho màn Khám phá', () {
    final now = DateTime.utc(2026, 12, 5, 10);
    expect(timeAgo(now, now), '1 phút trước');
    expect(
      timeAgo(now.subtract(const Duration(minutes: 25)), now),
      '25 phút trước',
    );
    expect(timeAgo(now.subtract(const Duration(hours: 3)), now), '3 giờ trước');
    expect(timeAgo(now.subtract(const Duration(hours: 30)), now), 'Hôm qua');
    expect(timeAgo(now.subtract(const Duration(days: 4)), now), '4 ngày trước');
  });

  test('bỏ dấu để tìm phường', () {
    expect(fold('Phường An Khánh'), 'phuong an khanh');
    expect(fold('Đà Nẵng'), 'da nang');
  });

  test('điểm đánh giá bỏ ".0"', () {
    expect(ratingText(5), '5');
    expect(ratingText(4.8), '4.8');
  });
}
