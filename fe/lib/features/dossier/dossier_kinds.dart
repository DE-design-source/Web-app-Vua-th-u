/// Loại công trình CTV chọn khi gửi hồ sơ (trường `kind` của máy chủ).
class DossierKind {
  const DossierKind(this.key, this.label);

  final String key;
  final String label;
}

/// Danh sách cố định, khớp với máy chủ Vua Thầu; dùng khi `GET /config` không gửi `kinds`.
const List<DossierKind> dossierKinds = [
  DossierKind('nha_pho', 'Nhà phố'),
  DossierKind('biet_thu', 'Biệt thự'),
  DossierKind('nha_xuong', 'Nhà xưởng, kho'),
  DossierKind('can_ho', 'Căn hộ dịch vụ, chung cư mini'),
  DossierKind('toa_nha', 'Văn phòng, toà nhà'),
  DossierKind('khac', 'Khác'),
];

/// Danh sách máy chủ gửi (khoá → nhãn) nếu có, không thì dùng [dossierKinds].
List<DossierKind> dossierKindsFrom(Map<String, String> server) => server.isEmpty
    ? dossierKinds
    : [for (final e in server.entries) DossierKind(e.key, e.value)];
