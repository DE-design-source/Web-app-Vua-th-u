String _dayMonth(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

/// Lời nhắn soạn sẵn gửi chủ nhà ở màn Báo cáo cho khách hàng (CTV sửa được trước khi gửi).
String customerReportMessage({
  required String name,
  required String address,
  required String stage,
  required DateTime day,
}) {
  final hi = name.trim().isEmpty ? 'Chào anh/chị' : 'Chào ${name.trim()}';
  final where = address.trim().isEmpty
      ? 'công trình nhà mình'
      : 'công trình ${address.trim()}';
  final st = stage.trim().isEmpty
      ? ''
      : ', giai đoạn ${stage.trim().toLowerCase()}';
  return '$hi, em là cộng tác viên Vua Thầu. Hôm nay (${_dayMonth(day)}) '
      'em đã chụp cập nhật $where$st ạ.';
}
