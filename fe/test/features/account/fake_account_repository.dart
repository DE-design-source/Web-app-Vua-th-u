import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/account/account_repository.dart';

import '../../support/fakes.dart';

class FakeAccountRepository implements AccountRepository {
  final List<String> calls = [];

  /// Đặt thì mọi lần gọi máy chủ báo lỗi này.
  ApiException? failWith;

  @override
  Future<MeModel> saveBank({
    required String name,
    required String number,
    required String owner,
  }) async {
    calls.add('saveBank $name');
    if (failWith case final e?) throw e;
    return MeModel.fromJson(meJson);
  }

  @override
  Future<String> deleteAccount() async {
    calls.add('deleteAccount');
    if (failWith case final e?) throw e;
    return deleteMessage;
  }

  /// Câu báo máy chủ trả khi xoá tài khoản.
  String deleteMessage = 'Đã xoá tài khoản và thông tin cá nhân của bạn.';
}
