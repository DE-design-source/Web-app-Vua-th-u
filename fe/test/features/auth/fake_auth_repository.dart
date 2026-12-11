import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/auth_repository.dart';
import 'package:buildmap/features/auth/division_model.dart';

/// Trả lời theo vai trò gửi lên; vai trò không có trong [replies] ném [ApiException] trong [errors].
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.replies = const {},
    this.errors = const {},
    this.divisionList = fakeDivisions,
    this.divisionError,
    this.registerError,
    this.legacyContractor = false,
  });

  /// Máy chủ cũ: đăng ký nhà thầu chỉ trả câu báo, chưa cấp phiên.
  final bool legacyContractor;

  final Map<UserRole, PhoneResultModel> replies;
  final Map<UserRole, ApiException> errors;
  final List<DivisionModel> divisionList;
  ApiException? divisionError;
  final ApiException? registerError;
  final List<String> calls = [];

  /// Lần gửi đăng ký CTV gần nhất.
  RegisterInput? registerInput;

  /// Lần gửi đăng ký nhà thầu gần nhất.
  ContractorRegisterInput? contractorInput;

  @override
  Future<PhoneResultModel> phone(String phone, {required UserRole as}) async {
    calls.add('phone $phone ${as.api}');
    final error = errors[as];
    if (error != null) throw error;
    return replies[as] ?? PhoneResultModel(phone: phone, session: null);
  }

  @override
  Future<AuthSessionModel> register(RegisterInput input) async {
    calls.add('register ${input.phone}');
    registerInput = input;
    return const AuthSessionModel(accessToken: 'new');
  }

  @override
  Future<ContractorRegisterResult> registerContractor(
    ContractorRegisterInput input,
  ) async {
    calls.add('register-nt ${input.phone}');
    contractorInput = input;
    final error = registerError;
    if (error != null) throw error;
    if (legacyContractor) {
      return ContractorRegisterResult(
        message:
            'Đã gửi đăng ký nhà thầu ${input.company}. '
            'Vua Thầu xác minh xong, nhập số ${input.phone} để vào app.',
      );
    }
    return const ContractorRegisterResult(
      message: 'Đã tạo tài khoản nhà thầu.',
      session: AuthSessionModel(accessToken: 'nt'),
    );
  }

  @override
  Future<List<DivisionModel>> divisions() async {
    calls.add('divisions');
    final error = divisionError;
    if (error != null) throw error;
    return divisionList;
  }
}

const List<DivisionModel> fakeDivisions = [
  DivisionModel(name: 'Đà Nẵng', wards: ['Hải Châu', 'Thanh Khê']),
  DivisionModel(name: 'TP. Hồ Chí Minh', wards: ['Bến Thành', 'Sài Gòn']),
];

const PhoneResultModel signedInReply = PhoneResultModel(
  phone: '0900000001',
  session: AuthSessionModel(accessToken: 'tok'),
);

ApiException wrongRole(String role) => ApiException(
  'Số 0900000001 là tài khoản $role. Chọn "$role" để đăng nhập.',
  code: 'conflict',
  status: 409,
);

/// `GET /me` của nhà thầu: không có `money`.
const Map<String, Object?> contractorMeJson = {
  'user': {
    'id': 9,
    'username': '0900000001',
    'name': 'Công ty Xây dựng B',
    'role': 'nhathau',
    'bank': '',
    'locked': 0,
    'created_at': '2026-12-01T07:00:00+07:00',
    'updated_at': '2026-12-01T07:00:00+07:00',
  },
  'bank': {'name': '', 'no': '', 'owner': ''},
  'todo': 0,
};
