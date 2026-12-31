import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/utils/json_reader.dart';

class AuthSessionModel {
  const AuthSessionModel({required this.accessToken});

  factory AuthSessionModel.fromJson(Json json) =>
      AuthSessionModel(accessToken: json.str('access_token'));

  final String accessToken;
}

/// Kết quả nhập SĐT: [session] null nghĩa là SĐT chưa có tài khoản.
class PhoneResultModel {
  const PhoneResultModel({
    required this.phone,
    required this.session,
    this.ntPending = false,
    this.name = '',
  });

  factory PhoneResultModel.fromJson(Json json) {
    final token = json['access_token'];
    return PhoneResultModel(
      phone: json.str('phone'),
      session: json.flag('registered') && token is String && token.isNotEmpty
          ? AuthSessionModel(accessToken: token)
          : null,
      ntPending: json['nt_pending'] == true,
      name: json['name'] is String ? json['name'] as String : '',
    );
  }

  final String phone;
  final AuthSessionModel? session;

  /// Tên ở tài khoản vai trò khác của cùng SĐT: điền sẵn khi đăng ký vai trò này.
  final String name;

  /// Chọn "Nhà thầu", SĐT đã gửi đăng ký nhà thầu, Vua Thầu chưa xác minh.
  final bool ntPending;
}

/// Kết quả bấm Tiếp tục ở màn đăng nhập.
sealed class PhoneOutcome {
  const PhoneOutcome();
}

final class PhoneSignedIn extends PhoneOutcome {
  const PhoneSignedIn();
}

/// SĐT chưa có tài khoản với vai trò đã chọn.
final class PhoneNotRegistered extends PhoneOutcome {
  const PhoneNotRegistered(
    this.phone, {
    this.ntPending = false,
    this.name = '',
  });

  final String phone;
  final bool ntPending;
  final String name;
}

/// Đối số mở các trang đăng ký: SĐT đã nhập và tên điền sẵn (có thể rỗng).
class RegisterArgs {
  const RegisterArgs(this.phone, {this.name = ''});

  /// Nhận cả kiểu cũ (chỉ SĐT).
  factory RegisterArgs.from(Object? arguments) => switch (arguments) {
    final RegisterArgs args => args,
    final String phone => RegisterArgs(phone),
    _ => const RegisterArgs(''),
  };

  final String phone;
  final String name;
}

/// Chọn nhầm vai trò: SĐT là tài khoản [suggested].
final class PhoneWrongRole extends PhoneOutcome {
  const PhoneWrongRole(this.suggested);

  final UserRole suggested;
}

/// SĐT sai hoặc máy chủ báo lỗi; câu báo nằm ở controller.
final class PhoneFailed extends PhoneOutcome {
  const PhoneFailed();
}

class RegisterInput {
  const RegisterInput({
    required this.name,
    required this.phone,
    this.province = '',
    this.bankName = '',
    this.bankNumber = '',
    this.bankOwner = '',
  });

  final String name;
  final String phone;
  final String province;
  final String bankName;
  final String bankNumber;
  final String bankOwner;

  Map<String, Object?> toJson() => {
    'name': name,
    'phone': phone,
    'role': 'ctv',
    if (province.isNotEmpty) 'province': province,
    if (bankName.isNotEmpty) 'bank_name': bankName,
    if (bankNumber.isNotEmpty) 'bank_no': bankNumber,
    if (bankOwner.isNotEmpty) 'bank_owner': bankOwner,
  };
}

/// Hạng mục nhà thầu chọn khi đăng ký trong app.
const List<String> contractorCategories = [
  'Nhà phố',
  'Biệt thự',
  'Căn hộ',
  'Sửa chữa',
  'Văn phòng',
  'Nội thất',
];

/// Máy chủ nhận tối đa 10 hạng mục.
const int maxContractorCategories = 10;

/// "Bạn đang cần gì?" của tài khoản Cá nhân (màn 4a).
const List<String> personalNeeds = [
  'Chụp ảnh công trình',
  'Theo dõi công trình',
  'Báo cáo khách hàng',
];

/// Vai trò chọn khi tạo tài khoản (bước 1/2). Cá nhân và Doanh nghiệp đều dùng app nhà thầu.
/// [appraiser]: thẩm định viên, tài khoản do admin tạo trên web; chọn thì về màn nhập SĐT với `as: "thamdinh"`.
enum SignupRole { personal, business, ctv, appraiser }

/// Kết quả `POST /auth/register-nt`: có [session] thì vào app ngay;
/// máy chủ cũ (chờ xác minh) chỉ trả [message].
class ContractorRegisterResult {
  const ContractorRegisterResult({required this.message, this.session});

  factory ContractorRegisterResult.fromJson(Json json) {
    final token = json['access_token'];
    return ContractorRegisterResult(
      message: json.str('message'),
      session: token is String && token.isNotEmpty
          ? AuthSessionModel(accessToken: token)
          : null,
    );
  }

  final String message;
  final AuthSessionModel? session;
}

/// `POST /auth/register-nt`: nhà thầu tự đăng ký, vào app ngay.
class ContractorRegisterInput {
  const ContractorRegisterInput({
    required this.name,
    required this.phone,
    required this.company,
    this.categories = const [],
    this.province = '',
    this.ward = '',
    this.street = '',
    this.personal = false,
    this.needs = const [],
  });

  final String name;
  final String phone;
  final String company;
  final List<String> categories;
  final String province;
  final String ward;
  final String street;

  /// Tài khoản Cá nhân: không cần tên công ty, gửi kèm [needs].
  final bool personal;
  final List<String> needs;

  Map<String, Object?> toJson() => {
    'name': name,
    'phone': phone,
    'company': company,
    'categories': categories.take(maxContractorCategories).toList(),
    'province': province,
    'ward': ward,
    'street': street,
    if (personal) 'kind': 'ca_nhan',
    if (personal) 'needs': needs,
  };
}
