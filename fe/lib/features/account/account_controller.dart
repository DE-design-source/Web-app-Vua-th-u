import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/utils/validators.dart';
import 'package:buildmap/features/account/account_repository.dart';
import 'package:flutter/foundation.dart';

class AccountController extends ChangeNotifier {
  AccountController(this._repository, this._session);

  final AccountRepository _repository;
  final SessionController _session;
  bool _disposed = false;

  bool busy = false;
  String error = '';
  Map<String, String> fields = const {};

  Future<bool> saveBank({
    required String name,
    required String number,
    required String owner,
  }) async {
    final invalid = <String, String>{
      'bankName': ?validateRequired(name, 'ngân hàng'),
      'bankNumber': ?validateBankNumber(number),
      'bankOwner': ?validateRequired(owner, 'tên chủ tài khoản'),
    };
    if (invalid.isNotEmpty) {
      _set(fields: invalid);
      return false;
    }
    return _run(
      () async => _session.updateMe(
        await _repository.saveBank(name: name, number: number, owner: owner),
      ),
    );
  }

  /// Xoá xong: về chế độ khách, báo câu của máy chủ, quên SĐT đã xoá.
  Future<bool> deleteAccount() => _run(() async {
    final message = await _repository.deleteAccount();
    await _session.signOut(
      notice: message.isEmpty ? SessionController.deletedNotice : message,
      forget: true,
    );
  });

  Future<bool> _run(Future<void> Function() action) async {
    if (busy) return false;
    _set(busy: true);
    try {
      await action();
      _set();
      return true;
    } on ApiException catch (e) {
      _set(error: e.fields.isEmpty ? e.message : '', fields: e.fields);
      return false;
    }
  }

  void _set({
    bool busy = false,
    String error = '',
    Map<String, String> fields = const {},
  }) {
    if (_disposed) return;
    this.busy = busy;
    this.error = error;
    this.fields = fields;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
