import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_review.dart';
import 'package:flutter_test/flutter_test.dart';

NtUploadResult _result({int? logId = 70, List<String> skipped = const []}) =>
    NtUploadResult(
      logId: logId,
      photos: 1,
      videos: 0,
      skipped: skipped,
      message: '',
    );

void main() {
  test('tải xong trọn vẹn: báo thành công', () {
    final notice = ntUploadNotice('', _result());
    expect(notice.text, 'Đã lưu nhật ký.');
    expect(notice.failed, isFalse);
  });

  test('có tệp bị bỏ qua hoặc lưu vào máy lỗi: báo lỗi kèm đã lưu', () {
    final skipped = ntUploadNotice('', _result(skipped: ['a.jpg: trùng']));
    expect(skipped.text, 'Bỏ qua: a.jpg: trùng\nĐã lưu nhật ký.');
    expect(skipped.failed, isTrue);
    expect(
      ntUploadNotice('Chưa lưu được ảnh vào máy.', _result()).failed,
      isTrue,
    );
  });

  test('tải lỗi: chỉ báo lỗi lưu vào máy (lỗi tải nằm trên nút Tải lên)', () {
    expect(ntUploadNotice('', null).text, isEmpty);
    final notice = ntUploadNotice('Chưa lưu được ảnh vào máy.', null);
    expect(notice.text, 'Chưa lưu được ảnh vào máy.');
    expect(notice.failed, isTrue);
  });
}
