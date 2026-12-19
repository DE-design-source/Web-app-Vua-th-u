import 'package:buildmap/core/utils/company_name.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('displayCompanyName', () {
    test('chữ HOA thành hoa chữ đầu, viết tắt giữ hoa, Cty -> Công Ty', () {
      expect(
        displayCompanyName('CÔNG TY XÂY DỰNG AN CƯ VIỆT'),
        'Công Ty Xây Dựng An Cư Việt',
      );
      expect(
        displayCompanyName('Xây Dựng Tư Nhân PHÚ QUÍ'),
        'Xây Dựng Tư Nhân Phú Quí',
      );
      expect(
        displayCompanyName('công ty tnhh xd hùng phát'),
        'Công Ty TNHH XD Hùng Phát',
      );
      expect(
        displayCompanyName('cty cp đt  xây   dựng'),
        'Công Ty CP ĐT Xây Dựng',
      );
    });

    test('tên viết thường: viết tắt ngắn và kiểu SmartCons giữ nguyên', () {
      expect(displayCompanyName('Xây dựng ABC'), 'Xây Dựng ABC');
      expect(displayCompanyName('SmartCons xây dựng'), 'SmartCons Xây Dựng');
      expect(displayCompanyName('KIM HAO LE'), 'Kim Hao Le');
    });

    test('bỏ mã số thuế / doanh nghiệp', () {
      expect(
        displayCompanyName('cty TNHH THIẾT KẾ XÂY DỰNG AN PHÚ MSDN 3703029336'),
        'Công Ty TNHH Thiết Kế Xây Dựng An Phú',
      );
      expect(
        displayCompanyName('Công ty Hòa Bình - MST: 0312-345-678'),
        'Công Ty Hòa Bình',
      );
      expect(
        displayCompanyName('Công ty Minh Long (Mã số thuế 0312345678)'),
        'Công Ty Minh Long',
      );
    });

    test('tên viết hoa thường cũng viết hoa chữ đầu mỗi chữ (giống web)', () {
      expect(
        displayCompanyName('Công ty TNHH Xây dựng Hùng Phát'),
        'Công Ty TNHH Xây Dựng Hùng Phát',
      );
      expect(displayCompanyName('Cty tnhh Hòa Bình'), 'Công Ty TNHH Hòa Bình');
    });

    test('không có chữ cái (chỉ SĐT) trả nguyên, null rỗng', () {
      expect(displayCompanyName(' 0912345678 '), '0912345678');
      expect(displayCompanyName(null), '');
    });
  });

  group('companyInitials', () {
    test('hai chữ có nghĩa đầu tiên, bỏ loại hình và mã số', () {
      expect(companyInitials('Công Ty TNHH Xây Dựng Hùng Phát'), 'HP');
      expect(companyInitials('Cty CP Thương mại và Dịch vụ An'), 'A');
      expect(
        companyInitials('cty TNHH THIẾT KẾ XÂY DỰNG AN PHÚ MSDN 3703029336'),
        'AP',
      );
      expect(companyInitials('Thành Công Group'), 'TC');
    });

    test('cùng một kết quả cho mọi cách viết', () {
      expect(
        companyInitials('CÔNG TY TNHH HÙNG PHÁT'),
        companyInitials('cty tnhh hùng phát'),
      );
    });

    test('chỉ có chữ loại hình, không có chữ cái', () {
      expect(companyInitials('Công ty TNHH'), 'CT');
      expect(companyInitials('0912345678'), '?');
      expect(companyInitials('  '), '?');
    });
  });
}
