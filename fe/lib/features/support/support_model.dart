import 'package:buildmap/core/utils/json_reader.dart';

/// Hồ sơ gắn với câu hỏi; [status] giữ mã của máy chủ (`cho_duyet`...).
class SupportHouse {
  const SupportHouse({
    required this.id,
    required this.code,
    required this.status,
    required this.address,
    required this.photos,
  });

  factory SupportHouse.fromJson(Json json) => SupportHouse(
    id: json.integer('id'),
    code: json.str('code'),
    status: json.str('status'),
    address: json['address'] is String ? json.str('address') : '',
    photos: json.intOrNull('photos') ?? 0,
  );

  final int id;
  final String code;
  final String status;
  final String address;
  final int photos;
}

/// Người gửi một tin.
enum SupportSender {
  user,
  staff,
  ai,
  system;

  /// Mã lạ coi như tin hệ thống (hiện giữa, chữ mờ).
  static SupportSender of(String value) => SupportSender.values.firstWhere(
    (s) => s.name == value,
    orElse: () => SupportSender.system,
  );
}

/// Một câu hỏi (`thread` của máy chủ).
class SupportThread {
  const SupportThread({
    required this.id,
    required this.topic,
    required this.title,
    required this.house,
    required this.isOpen,
    required this.rating,
    required this.staffName,
    required this.lastText,
    required this.lastSender,
    required this.lastAt,
    required this.unread,
  });

  factory SupportThread.fromJson(Json json) => SupportThread(
    id: json.integer('id'),
    topic: json.str('topic'),
    title: json['title'] is String ? json.str('title') : '',
    house: switch (json.objectOrNull('house')) {
      final house? => SupportHouse.fromJson(house),
      null => null,
    },
    isOpen: json.str('status') != 'closed',
    rating: json.intOrNull('rating'),
    staffName: json['staff_name'] is String ? json.str('staff_name') : '',
    lastText: json['last_text'] is String ? json.str('last_text') : '',
    lastSender: SupportSender.of(
      json['last_sender'] is String ? json.str('last_sender') : '',
    ),
    lastAt: json.timeOrNull('last_at'),
    unread: json.intOrNull('unread') ?? 0,
  );

  final int id;

  /// Chủ đề: `tien`, `ho_so`, `xac_minh`... (xem `support_topics.dart`).
  final String topic;
  final String title;
  final SupportHouse? house;
  final bool isOpen;

  /// 1 Chưa, 2 Tạm được, 3 Rất tốt; null khi chưa đánh giá.
  final int? rating;

  /// Nhân viên trả lời gần nhất; rỗng khi chưa có ai.
  final String staffName;
  final String lastText;
  final SupportSender lastSender;
  final DateTime? lastAt;
  final int unread;

  bool get needsRating => !isOpen && rating == null;
}

/// Một tin trong câu hỏi; [hasPhoto]: tải ảnh qua repository.
class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.sender,
    required this.senderName,
    required this.body,
    required this.hasPhoto,
    required this.createdAt,
  });

  factory SupportMessage.fromJson(Json json) => SupportMessage(
    id: json.integer('id'),
    sender: SupportSender.of(json.str('sender')),
    senderName: json['sender_name'] is String ? json.str('sender_name') : '',
    body: json['body'] is String ? json.str('body') : '',
    hasPhoto: json['photo'] == true,
    createdAt: json.timeOrNull('created_at'),
  );

  final int id;
  final SupportSender sender;
  final String senderName;
  final String body;
  final bool hasPhoto;
  final DateTime? createdAt;
}

/// Giờ nhân viên trả lời, máy chủ tính sẵn đang trong giờ hay không.
class SupportHours {
  const SupportHours({required this.openNow, required this.nextOpen});

  factory SupportHours.fromJson(Json json) => SupportHours(
    openNow: json['open_now'] != false,
    nextOpen: json['next_open'] is String ? json.str('next_open') : '',
  );

  final bool openNow;

  /// "8:00 sáng mai", "8:00 thứ hai"; rỗng khi đang trong giờ.
  final String nextOpen;
}

/// Một câu hỏi kèm các tin và giờ làm việc (`{thread, messages, hours}`).
class SupportConversation {
  const SupportConversation({
    required this.thread,
    required this.messages,
    required this.hours,
  });

  factory SupportConversation.fromJson(Json json) => SupportConversation(
    thread: SupportThread.fromJson(json.object('thread')),
    messages: json.listOf('messages', SupportMessage.fromJson),
    hours: switch (json.objectOrNull('hours')) {
      final hours? => SupportHours.fromJson(hours),
      null => const SupportHours(openNow: true, nextOpen: ''),
    },
  );

  final SupportThread thread;
  final List<SupportMessage> messages;
  final SupportHours hours;
}

/// Số câu hỏi có trả lời chưa xem, kèm câu mới nhất.
class SupportUnread {
  const SupportUnread({required this.count, required this.latest});

  factory SupportUnread.fromJson(Json json) => SupportUnread(
    count: json.intOrNull('count') ?? 0,
    latest: switch (json.objectOrNull('latest')) {
      final t? => SupportThread.fromJson(t),
      null => null,
    },
  );

  final int count;
  final SupportThread? latest;
}
