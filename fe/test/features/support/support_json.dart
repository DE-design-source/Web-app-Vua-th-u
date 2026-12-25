/// JSON mẫu của chat hỗ trợ theo hợp đồng `docs/02-ky-thuat/api-ctv.md`.
library;

Map<String, Object?> houseJson({int id = 1176, String status = 'cho_duyet'}) =>
    {
      'id': id,
      'code': 'HS-0$id',
      'status': status,
      'address': '12 Lê Lợi, Hải Châu',
      'photos': 5,
    };

Map<String, Object?> threadJson({
  int id = 3,
  String topic = 'tien',
  String title = 'Khi nào chuyển tiền',
  String status = 'open',
  Object? rating,
  String staffName = '',
  String lastSender = 'user',
  String lastText = 'Bao giờ em nhận tiền?',
  int unread = 0,
  Map<String, Object?>? house,
  String lastAt = '2026-12-20T09:30:00+07:00',
}) => {
  'id': id,
  'user_id': 7,
  'user_name': 'Nguyễn Văn A',
  'user_phone': '0900000001',
  'user_role': 'ctv',
  'topic': topic,
  'title': title,
  'house': house,
  'status': status,
  'rating': rating,
  'rating_note': '',
  'staff_name': staffName,
  'last_text': lastText,
  'last_sender': lastSender,
  'last_at': lastAt,
  'closed_at': null,
  'created_at': '2026-12-20T09:00:00+07:00',
  'unread': unread,
};

Map<String, Object?> messageJson({
  int id = 10,
  String sender = 'user',
  String senderName = '',
  String body = 'Bao giờ em nhận tiền?',
  bool photo = false,
  String at = '2026-12-20T09:00:00+07:00',
}) => {
  'id': id,
  'thread_id': 3,
  'sender': sender,
  'sender_name': senderName,
  'body': body,
  'photo': photo,
  'created_at': at,
};

Map<String, Object?> hoursJson({bool openNow = true}) => {
  'open_min': 480,
  'close_min': 1050,
  'days': 126,
  'text': '8:00 - 17:30, thứ hai - thứ bảy',
  'open_now': openNow,
  'next_open': openNow ? '' : '8:00 sáng mai',
};

Map<String, Object?> conversationJson({
  Map<String, Object?>? thread,
  List<Map<String, Object?>>? messages,
  bool openNow = true,
}) => {
  'thread': thread ?? threadJson(),
  'messages':
      messages ??
      [
        messageJson(),
        messageJson(
          id: 11,
          sender: 'ai',
          body: 'Kế toán chuyển tiền vào thứ sáu.',
          at: '2026-12-20T09:01:00+07:00',
        ),
      ],
  'hours': hoursJson(openNow: openNow),
};
