import 'package:buildmap/core/utils/json_reader.dart';

/// Vai trò tài khoản; máy chủ gửi "ctv", "nhathau", vai trò khác (nhân viên) là [other].
/// [appraiser] chỉ là ô "Thẩm định" chọn khi đăng nhập (`as: "thamdinh"`): tài khoản vào được
/// vẫn là CTV có cờ `appraiser` (góp ý 16/12/2026), `/me` không trả vai trò này cho app.
enum UserRole {
  ctv('ctv'),
  nhathau('nhathau'),
  appraiser('thamdinh'),
  other('');

  const UserRole(this.api);

  final String api;

  static UserRole fromApi(String value) => switch (value) {
    'ctv' => ctv,
    'nhathau' => nhathau,
    'thamdinh' => appraiser,
    _ => other,
  };
}

class UserModel {
  const UserModel({
    required this.id,
    required this.phone,
    required this.name,
    required this.province,
    this.role = UserRole.ctv,
    this.isAppraiser = false,
  });

  /// Thiếu `role` (dữ liệu cũ) coi là CTV; thiếu `appraiser` coi là không có quyền thẩm định.
  factory UserModel.fromJson(Json json) {
    final role = json['role'];
    return UserModel(
      id: json.integer('id'),
      phone: json.str('username'),
      name: json.str('name'),
      province: '',
      role: role is String ? UserRole.fromApi(role) : UserRole.ctv,
      isAppraiser: json['appraiser'] == true,
    );
  }

  final int id;
  final String phone;
  final String name;
  final String province;
  final UserRole role;

  /// Admin bật cờ "Thẩm định viên" cho tài khoản CTV (góp ý 16/12/2026).
  final bool isAppraiser;

  bool get isContractor => role == UserRole.nhathau;

  /// CTV có cờ thẩm định: app hiện thêm mục "Thẩm định", phần CTV giữ nguyên.
  bool get canAppraise => role == UserRole.ctv && isAppraiser;
}

/// Tài khoản nhận tiền: {name, no, owner} của máy chủ.
class BankModel {
  const BankModel({
    required this.name,
    required this.number,
    required this.owner,
  });

  /// Máy chủ luôn gửi object; chưa khai thì các ô rỗng → null.
  static BankModel? fromJsonOrNull(Json? json) {
    if (json == null) return null;
    final bank = BankModel.fromJson(json);
    return bank.name.isEmpty && bank.number.isEmpty ? null : bank;
  }

  /// Máy chủ gửi đủ số tài khoản; app chỉ giữ 4 số cuối để hiển thị.
  factory BankModel.fromJson(Json json) => BankModel(
    name: json.str('name'),
    number: _mask(json.str('no')),
    owner: json.str('owner'),
  );

  static String _mask(String no) =>
      no.length <= 4 ? no : '****${no.substring(no.length - 4)}';

  final String name;
  final String number;
  final String owner;
}

class MoneyModel {
  const MoneyModel({
    required this.paid,
    required this.owed,
    required this.approved,
    required this.reviewing,
  });

  static const MoneyModel zero = MoneyModel(
    paid: 0,
    owed: 0,
    approved: 0,
    reviewing: 0,
  );

  factory MoneyModel.fromJson(Json json) => MoneyModel(
    paid: json.integer('paid'),
    owed: json.integer('owed'),
    approved: json.integer('approved'),
    reviewing: json.integer('reviewing'),
  );

  final int paid;
  final int owed;
  final int approved;
  final int reviewing;
}

class MeModel {
  const MeModel({
    required this.user,
    required this.bank,
    required this.money,
    required this.todo,
  });

  /// Nhà thầu: máy chủ không gửi `money` → [MoneyModel.zero].
  factory MeModel.fromJson(Json json) {
    final bank = json.objectOrNull('bank');
    final money = json.objectOrNull('money');
    return MeModel(
      user: UserModel.fromJson(json.object('user')),
      bank: BankModel.fromJsonOrNull(bank),
      money: money == null ? MoneyModel.zero : MoneyModel.fromJson(money),
      todo: json.intOrNull('todo') ?? 0,
    );
  }

  final UserModel user;
  final BankModel? bank;
  final MoneyModel money;
  final int todo;
}
