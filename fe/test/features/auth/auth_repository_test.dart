import 'dart:convert';

import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('gửi SĐT kèm vai trò đã chọn', () async {
    Object? body;
    final server = FakeServer();
    server.routes['POST /auth/phone'] = (request) {
      body = jsonDecode(request.body);
      return (
        200,
        ok({
          'registered': true,
          'phone': '0900000001',
          'access_token': 'tok',
          'user': meJson['user'],
        }),
      );
    };
    final result = await ApiAuthRepository(server.client())
        .phone('0900000001', as: UserRole.nhathau);
    expect(body, {'phone': '0900000001', 'as': 'nhathau'});
    expect(result.session?.accessToken, 'tok');
    expect(result.ntPending, isFalse);
  });

  test('nhà thầu chưa xác minh: đọc nt_pending', () async {
    final server = FakeServer()
      ..on('POST /auth/phone', {
        'registered': false,
        'phone': '0912345678',
        'nt_pending': true,
        'user': null,
        'access_token': '',
      });
    final result = await ApiAuthRepository(server.client())
        .phone('0912345678', as: UserRole.nhathau);
    expect(result.session, isNull);
    expect(result.ntPending, isTrue);
    expect(result.phone, '0912345678');
  });

  test('đăng ký nhà thầu: gửi đủ trường, nhận phiên đăng nhập', () async {
    Object? body;
    final server = FakeServer();
    server.routes['POST /auth/register-nt'] = (request) {
      body = jsonDecode(request.body);
      return (
        201,
        ok({
          'message': 'Đã tạo tài khoản nhà thầu Công ty B.',
          'access_token': 'tok-nt',
          'expires_in': 3600,
        }),
      );
    };
    final result = await ApiAuthRepository(server.client()).registerContractor(
      const ContractorRegisterInput(
        name: 'Nguyễn Văn A',
        phone: '0912345678',
        company: 'Công ty B',
        categories: ['Nhà phố', 'Căn hộ'],
        province: 'Đà Nẵng',
        ward: 'Hải Châu',
        street: '12 Lê Lợi',
      ),
    );
    expect(result.message, 'Đã tạo tài khoản nhà thầu Công ty B.');
    expect(result.session?.accessToken, 'tok-nt');
    expect(body, {
      'name': 'Nguyễn Văn A',
      'phone': '0912345678',
      'company': 'Công ty B',
      'categories': ['Nhà phố', 'Căn hộ'],
      'province': 'Đà Nẵng',
      'ward': 'Hải Châu',
      'street': '12 Lê Lợi',
    });
  });

  test('đăng ký nhà thầu, máy chủ cũ: chỉ có câu báo, không phiên', () async {
    final server = FakeServer();
    server.routes['POST /auth/register-nt'] = (_) =>
        (201, ok({'message': 'Đã gửi đăng ký nhà thầu Công ty B.'}));
    final result = await ApiAuthRepository(server.client()).registerContractor(
      const ContractorRegisterInput(
        name: 'Nguyễn Văn A',
        phone: '0912345678',
        company: 'Công ty B',
      ),
    );
    expect(result.message, 'Đã gửi đăng ký nhà thầu Công ty B.');
    expect(result.session, isNull);
  });

  test('tỉnh / phường: đọc mảng không có phong bì', () async {
    final server = FakeServer();
    server.routes['GET /geo/divisions'] = (_) => (
      200,
      [
        {
          'name': 'Đà Nẵng',
          'full': 'Thành phố Đà Nẵng',
          'wards': ['Hải Châu', 'Thanh Khê'],
        },
      ],
    );
    final list = await ApiAuthRepository(server.client()).divisions();
    expect(list.single.name, 'Đà Nẵng');
    expect(list.single.wards, ['Hải Châu', 'Thanh Khê']);
  });
}
