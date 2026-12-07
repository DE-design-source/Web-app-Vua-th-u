/// JSON mẫu theo đúng máy chủ Vua Thầu cho phần nhà thầu.
library;

Map<String, Object?> ntProfileJson({
  String company = 'Công ty TNHH Xây dựng Hùng Phát',
  bool hasLogo = false,
}) => {
  'user_id': 9,
  'company': company,
  'specialties': ['Nhà phố', 'Biệt thự'],
  'regions': 'Đà Nẵng',
  'years': 12,
  'verified': true,
  'rating': 4.8,
  'reviews': 3,
  'views': 40,
  'brand': 'Hùng Phát',
  'has_logo': hasLogo,
  'logo_size': 2,
  'show_badge': true,
};

Map<String, Object?> ntProjectJson({
  int id = 5,
  String name = 'Nhà phố Hải Châu',
  String status = 'dang_thi_cong',
  String? lastLog = '2026-12-04T17:30:00+07:00',
  int? cover = 31,
  String? finishedOn,
}) => {
  'id': id,
  'user_id': 9,
  'name': name,
  'address': '12 Lê Lợi, Phường Hải Châu, Đà Nẵng',
  'province': 'Đà Nẵng',
  'ward': 'Phường Hải Châu',
  'street': '12 Lê Lợi',
  'kind': 'Nhà phố',
  'status': status,
  'progress': status == 'hoan_thanh' ? 100 : 40,
  'started_on': '2026-11-20T00:00:00Z',
  'finished_on': finishedOn,
  'lat': 16.06,
  'lng': 108.22,
  'created_at': '2026-11-20T08:00:00+07:00',
  'updated_at': '2026-12-04T17:30:00+07:00',
  'logs': 4,
  'photos': 18,
  'videos': 1,
  'last_log': lastLog,
  'cover': cover,
  'house_id': null,
};

Map<String, Object?> ntSiteJson({int id = 88}) => {
  'id': id,
  'address': '45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng',
  'province_name': 'Đà Nẵng',
  'stage': 'Xây phần thô',
  'contractor': 'Hùng Phát',
  'at': '2026-12-01T09:00:00+07:00',
  'photos': 6,
  'cover_url': '/api/v1/public/photos/700?s=abc',
  'lat': 16.07,
  'lng': 108.2,
};

Map<String, Object?> ntHomeJson({
  List<Map<String, Object?>>? projects,
  List<Map<String, Object?>>? sites,
}) => {
  'user': {
    'id': 9,
    'username': '0905000111',
    'name': 'Trần Hùng',
    'role': 'nhathau',
    'bank': '',
    'locked': 0,
    'created_at': '2026-11-20T08:00:00+07:00',
    'updated_at': '2026-11-20T08:00:00+07:00',
  },
  'profile': ntProfileJson(),
  'projects': projects ?? [ntProjectJson()],
  'sites': sites ?? [ntSiteJson()],
  'stats': {
    'sites': 1,
    'projects': 1,
    'running': 1,
    'done': 0,
    'logs': 4,
    'views': 40,
  },
};

Map<String, Object?> ntLogJson({int id = 70, int projectId = 5}) => {
  'id': id,
  'project_id': projectId,
  'note': 'Cốp pha, Cốt thép. Lắp cốp pha cột tầng 2',
  'taken_at': '2026-12-04T17:30:00+07:00',
  'lat': 16.06,
  'lng': 108.22,
  'address': '12 Lê Lợi, Hải Châu, Đà Nẵng',
  'media': [
    {
      'id': 31,
      'log_id': id,
      'project_id': projectId,
      'kind': 'photo',
      'mime': 'image/jpeg',
      'size': 1200,
    },
    {
      'id': 32,
      'log_id': id,
      'project_id': projectId,
      'kind': 'video',
      'mime': 'video/mp4',
      'size': 9000,
      'src': '/api/v1/nt/videos/32?e=1&s=x',
    },
  ],
};

Map<String, Object?> ntDetailJson({String status = 'dang_thi_cong'}) => {
  'project': ntProjectJson(status: status),
  'photos': [
    {
      'id': 30,
      'log_id': 0,
      'project_id': 5,
      'kind': 'photo',
      'mime': 'image/jpeg',
      'size': 1000,
    },
  ],
  'logs': [ntLogJson()],
  'days': 15,
};

Map<String, Object?> ntExploreJson({bool mine = false}) => {
  'log_id': 70,
  'company': 'Hùng Phát',
  'verified': true,
  'kind': 'Tổng thầu',
  'phone': '0905000111',
  'project': 'Nhà phố Hải Châu',
  'address': '12 Lê Lợi, Hải Châu, Đà Nẵng',
  'note': 'Đổ bê tông sàn tầng 2',
  'taken_at': '2026-12-04T17:30:00+07:00',
  'lat': 16.06,
  'lng': 108.22,
  'distance_km': 2.4,
  'photos': ['/api/v1/public/bc/70-abc/photos/31'],
  'photo_count': 3,
  'portfolio': '/nt/9-abc',
  'mine': mine,
};

Map<String, Object?> ntUploadJson({int? logId = 70}) => {
  'log': logId == null ? null : ntLogJson(id: logId),
  'photos': 2,
  'videos': 1,
  'skipped': ['nhat-ky-3.jpg: ảnh đã có trong dự án'],
  'message': 'Đã lưu nhật ký.',
};

Map<String, Object?> ntPublicReportJson() => {
  'company': 'Hùng Phát',
  'regions': 'Đà Nẵng',
  'verified': true,
  'phone': '0905000111',
  'portfolio': '/nt/9-abc',
  'project': 'Nhà phố Hải Châu',
  'address': '12 Lê Lợi, Hải Châu, Đà Nẵng',
  'kind': 'Nhà phố',
  'status': 'dang_thi_cong',
  'progress': 40,
  'days': 15,
  'logs': 4,
  'total': 18,
  'note': 'Lắp cốp pha cột tầng 2',
  'taken_at': '2026-12-04T17:30:00+07:00',
  'gps': true,
  'lat': 16.06,
  'lng': 108.22,
  'log_address': '12 Lê Lợi, Hải Châu, Đà Nẵng',
  'photos': ['/api/v1/public/bc/70-abc/photos/31'],
  'videos': 1,
  'earlier': [
    {
      'taken_at': '2026-12-03T17:00:00+07:00',
      'note': 'Đổ móng',
      'gps': true,
      'address': '12 Lê Lợi',
      'photos': <String>[],
    },
  ],
};

const List<Map<String, Object?>> ntDivisionsJson = [
  {
    'code': 48,
    'name': 'Đà Nẵng',
    'full': 'Thành phố Đà Nẵng',
    'wards': ['Phường Hải Châu', 'Phường Thanh Khê'],
  },
  {
    'code': 79,
    'name': 'TP. Hồ Chí Minh',
    'full': 'Thành phố Hồ Chí Minh',
    'wards': ['Phường Sài Gòn'],
  },
];

Map<String, Object?> ntSiteDetailJson({int id = 88}) => {
  'id': id,
  'address': '45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng',
  'province_name': 'Đà Nẵng',
  'stage': 'Xây phần thô',
  'floors': 3,
  'contractor': 'Hùng Phát',
  'at': '2026-12-01T09:00:00+07:00',
  'lat': 16.07,
  'lng': 108.2,
  'photos': [
    {'url': '/api/v1/public/photos/700?s=abc', 'time': '2026-12-01 09:00'},
    {'url': '/api/v1/public/photos/701?s=def', 'time': '2026-12-01 09:01'},
  ],
};
