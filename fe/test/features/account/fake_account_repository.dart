import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/account/account_repository.dart';

import '../../support/fakes.dart';

class FakeAccountRepository implements AccountRepository {
  final List<String> calls = [];

  @override
  Future<MeModel> saveBank({
    required String name,
    required String number,
    required String owner,
  }) async {
    calls.add('saveBank $name');
    return MeModel.fromJson(meJson);
  }

  @override
  Future<String> deleteAccount() async {
    calls.add('deleteAccount');
    return deleteMessage;
  }

  /// Câu báo máy chủ trả khi xoá tài khoản.
  String deleteMessage = 'Đã xoá tài khoản và thông tin cá nhân của bạn.';
}
