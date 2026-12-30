/// Thành phố tiêu biểu đưa lên đầu danh sách tỉnh (góp ý 30/12/2026), theo tên máy chủ trả về.
const List<String> featuredProvinces = ['TP. Hồ Chí Minh', 'Hà Nội'];

/// [names] với thành phố tiêu biểu lên đầu, các tỉnh còn lại giữ nguyên thứ tự.
List<String> featuredProvincesFirst(List<String> names) => [
  for (final f in featuredProvinces)
    if (names.contains(f)) f,
  for (final n in names)
    if (!featuredProvinces.contains(n)) n,
];
