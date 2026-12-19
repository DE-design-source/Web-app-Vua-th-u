/// Tên công ty / nhà thầu để hiển thị, theo `displayCompanyName` của web Vua Thầu
/// (`frontend/src/utils/format.js`): chữ VIẾT HOA đổi thành viết hoa chữ đầu, viết tắt
/// giữ hoa, "Cty" -> "Công Ty"; bỏ mã số thuế / doanh nghiệp ("MSDN 3703029336").
/// Chỉ đổi cách hiển thị, không đổi dữ liệu gốc. Tên không có chữ cái (chỉ là SĐT) trả nguyên.
library;

/// Viết tắt pháp lý / ngành luôn viết hoa (giống web). Chữ không có nguyên âm
/// (TNHH, CP, XD...) cũng coi là viết tắt, bộ này chỉ cần viết tắt có nguyên âm.
const Set<String> _upWords = {
  'TNHH',
  'MTV',
  'CP',
  'CTCP',
  'TM',
  'DV',
  'XD',
  'SX',
  'XNK',
  'ĐT',
  'KT',
  'TK',
  'KTS',
  'PCCC',
  'TP',
  'HCM',
  'HN',
  'VN',
  'JSC',
  'LTD',
  'DNTN',
  'HTX',
  'TMDV',
  'TMXD',
  'XDTM',
  'DVTM',
  'SXTM',
  'TMSX',
  'ĐTXD',
  'XDDD',
  'KTXD',
  'NT',
  'MEP',
  'ICT',
  'ID',
  'IT',
};

const String _vowels =
    'aeiouyàáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹ';

final RegExp _word = RegExp(r'[\p{L}\p{M}]+', unicode: true);
final RegExp _letter = RegExp(r'\p{L}', unicode: true);

/// "MSDN 3703029336", "MST: 0312-345-678", "(Mã số thuế 0312345678)".
final RegExp _taxId = RegExp(
  r'[\s,;\-–(]*(?<![\p{L}])(?:MSDN|MSND|MSKD|MST|MSTDN|MSDT|Mã\s*số\s*thuế|Mã\s*số\s*DN|Mã\s*số\s*doanh\s*nghiệp)(?![\p{L}])\s*[:.]?\s*\d[\d\s.\-]*\)?',
  caseSensitive: false,
  unicode: true,
);
final RegExp _trailing = RegExp(r'[\s,;:\-–(]+$');

bool _noVowel(String w) {
  final lower = w.toLowerCase();
  for (var i = 0; i < lower.length; i++) {
    if (_vowels.contains(lower[i])) return false;
  }
  return true;
}

/// "cty TNHH THIẾT KẾ XÂY DỰNG AN PHÚ MSDN 3703029336" -> "Công Ty TNHH Thiết Kế Xây Dựng An Phú".
/// Viết hoa chữ cái đầu mỗi chữ (quy tắc đã thống nhất ở góp ý #64, giống hệt web).
String displayCompanyName(String? name) {
  var t = (name ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  if (!_letter.hasMatch(t)) return t;
  final stripped = t.replaceAll(_taxId, '').replaceAll(_trailing, '').trim();
  if (_letter.hasMatch(stripped)) t = stripped;
  // Tên không gõ kiểu viết hoa toàn bộ (quá nửa số chữ in hoa): viết tắt in hoa không
  // dấu tới 4 chữ (ABC) và kiểu SmartCons giữ nguyên, giống web và máy chủ (CompanyName).
  final words = [for (final m in _word.allMatches(t)) m[0] ?? ''];
  final caps = words
      .where(
        (w) => w.length >= 2 && w == w.toUpperCase() && w != w.toLowerCase(),
      )
      .length;
  final allUp = caps * 2 > words.length;
  return t.replaceAllMapped(_word, (m) {
    final w = m[0] ?? '';
    final up = w.toUpperCase();
    if (up == 'CTY') return 'Công Ty';
    final lo = w.toLowerCase();
    if (!allUp && _keepAsWritten(w, up, lo)) return w;
    if (_upWords.contains(up) || (w.length >= 2 && _noVowel(w))) return up;
    return lo[0].toUpperCase() + lo.substring(1);
  });
}

final RegExp _shortAbbr = RegExp(r'^[A-Z]{2,4}$');

bool _keepAsWritten(String w, String up, String lo) {
  if (w == up) return _shortAbbr.hasMatch(w);
  return w != lo && w[0] == up[0] && w != up[0] + lo.substring(1);
}

/// Cụm chữ loại hình / ngành nghề bỏ qua khi lấy chữ viết tắt (so chữ thường).
const List<List<String>> _fillers = [
  ['công', 'ty'],
  ['cty'],
  ['tập', 'đoàn'],
  ['doanh', 'nghiệp', 'tư', 'nhân'],
  ['cổ', 'phần'],
  ['một', 'thành', 'viên'],
  ['trách', 'nhiệm', 'hữu', 'hạn'],
  ['xây', 'dựng'],
  ['thương', 'mại'],
  ['dịch', 'vụ'],
  ['kiến', 'trúc'],
  ['nội', 'thất'],
  ['thiết', 'kế'],
  ['sản', 'xuất'],
  ['đầu', 'tư'],
  ['kỹ', 'thuật'],
  ['và'],
];

/// Chữ viết tắt (monogram) của tên công ty: chữ đầu của hai chữ có nghĩa đầu tiên, bỏ
/// "Công ty, TNHH, Xây dựng...", bỏ mã số thuế và số; chỉ lấy chữ cái.
/// "Công ty TNHH Xây dựng Hùng Phát" -> "HP"; "Cty CP Thương mại An" -> "A";
/// chỉ toàn chữ loại hình ("Công ty TNHH") thì lấy từ tên đầy đủ: "CT"; không có chữ: "?".
String companyInitials(String? name) {
  final words = [
    for (final m in _word.allMatches(displayCompanyName(name))) m[0] ?? '',
  ].where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  final lower = [for (final w in words) w.toLowerCase()];
  final meaningful = <String>[];
  var i = 0;
  while (i < words.length) {
    final skip = _fillerAt(lower, i);
    if (skip > 0) {
      i += skip;
      continue;
    }
    final up = words[i].toUpperCase();
    if (!_upWords.contains(up) &&
        !(words[i].length >= 2 && _noVowel(words[i]))) {
      meaningful.add(words[i]);
    }
    i++;
  }
  final pick = (meaningful.isNotEmpty ? meaningful : words).take(2);
  return pick.map((w) => w[0]).join().toUpperCase();
}

int _fillerAt(List<String> lower, int i) {
  for (final f in _fillers) {
    if (i + f.length > lower.length) continue;
    var match = true;
    for (var k = 0; k < f.length; k++) {
      if (lower[i + k] != f[k]) {
        match = false;
        break;
      }
    }
    if (match) return f.length;
  }
  return 0;
}
