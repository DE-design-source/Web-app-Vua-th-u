import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/widgets/home_company_card.dart';
import 'package:buildmap/features/contractor/widgets/home_project_row.dart';
import 'package:buildmap/features/contractor/widgets/home_site_row.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

import '../contractor_json.dart';

void main() {
  test('dòng phụ thẻ công ty: đánh giá, năm KN, hoặc nhắc cập nhật', () {
    expect(
      companyFacts(NtProfile.fromJson(ntProfileJson())),
      '★ 4,8 · 3 đánh giá · 12 năm KN',
    );
    expect(
      companyFacts(
        NtProfile.fromJson({...ntProfileJson(), 'reviews': 0, 'years': 0}),
      ),
      'Cập nhật hồ sơ công ty ở Tài khoản',
    );
  });

  test('dòng phụ công trình bỏ phần trống', () {
    expect(
      siteFacts(NtSite.fromJson(ntSiteJson())),
      'Xây phần thô · Đà Nẵng · chụp 01/12 · 6 ảnh',
    );
    expect(
      siteFacts(
        NtSite.fromJson({
          ...ntSiteJson(),
          'stage': '',
          'province_name': null,
          'at': null,
        }),
      ),
      '6 ảnh',
    );
  });

  test('tông nhãn cập nhật theo độ mới', () {
    expect(freshnessTone(const NtFreshDone()), AppStatusTone.draft);
    expect(freshnessTone(const NtFreshNoLog()), AppStatusTone.warn);
    expect(freshnessTone(const NtFreshToday()), AppStatusTone.ok);
    expect(freshnessTone(const NtFreshStale(3)), AppStatusTone.warn);
  });
}
