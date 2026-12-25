import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/appraisal/appraisal_model.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_tips.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_appraisal_repository.dart';

void main() {
  test('đọc một dòng công trình', () {
    final p = AppraisalProjectModel.fromJson(saleProjectJson(appraised: true));
    expect(p.id, 12);
    expect(p.code, 'HS-00012');
    expect(p.provinceName, 'Đà Nẵng');
    expect(p.floors, 3);
    expect(p.stage, 'Xây phần thô');
    expect(p.contractorPhone, '0905***789');
    expect(p.coverId, 101);
    expect(p.photos, 6);
    expect(p.isAppraised, isTrue);
    expect(p.at, DateTime.utc(2026, 12, 10, 2));
  });

  test('máy chủ chưa gửi appraised, ô null: vẫn đọc được', () {
    final p = AppraisalProjectModel.fromJson({
      ...saleProjectJson(coverId: null),
      'appraised': null,
      'floors': null,
      'lat': null,
      'lng': null,
    });
    expect(p.isAppraised, isFalse);
    expect(p.coverId, isNull);
    expect(p.floors, isNull);
    expect(p.appraised().isAppraised, isTrue);
  });

  test(
    'quét quanh tôi: đọc dist (mét), giữ khi gắn Đã chấm; thiếu thì null',
    () {
      final p = AppraisalProjectModel.fromJson({
        ...saleProjectJson(),
        'dist': 320,
      });
      expect(p.dist, 320);
      expect(p.appraised().dist, 320);
      expect(AppraisalProjectModel.fromJson(saleProjectJson()).dist, isNull);
    },
  );

  test('id sai kiểu báo dữ liệu sai', () {
    expect(
      () => AppraisalProjectModel.fromJson({...saleProjectJson(), 'id': 'x'}),
      throwsA(isA<ApiException>()),
    );
  });

  test('trang danh sách: còn trang sau thì hasMore', () {
    final page = AppraisalProjectPageModel.fromJson({
      'rows': [saleProjectJson(id: 1), saleProjectJson(id: 2)],
      'found': 45,
      'page': 1,
      'pages': 2,
    });
    expect(page.items.map((p) => p.id), [1, 2]);
    expect(page.found, 45);
    expect(page.hasMore, isTrue);
  });

  test('chi tiết có danh sách ảnh và giờ chụp', () {
    final d = AppraisalProjectDetailModel.fromJson({
      ...saleProjectJson(),
      'photo_list': [
        {'id': 5, 'time': '2026-12-10 08:30', 'lat': 16.0, 'lng': 108.0},
        {'id': 6, 'time': 'lạ', 'lat': null, 'lng': null},
      ],
    });
    expect(d.project.id, 12);
    expect(d.photos.map((p) => p.id), [5, 6]);
    expect(d.photos.first.takenAt, DateTime.utc(2026, 12, 10, 1, 30));
    expect(d.photos.last.takenAt, isNull);
  });

  test('phiếu: chỉ giữ tiêu chí đã biết, số sao 1..max_stars', () {
    final a = AppraisalModel.fromJson(
      appraisalJson(
        scores: {'ve_sinh': 3, 'be_tong': 9, 'la': 2, 'an_toan': 0},
        note: 'Gọn gàng',
        updatedAt: '2026-12-15T08:00:00+07:00',
      ),
    );
    expect(a.criteria.map((c) => c.label), [
      'Vệ Sinh Công Trình',
      'Độ Nét Bê Tông',
      'An Toàn Lao Động',
    ]);
    expect(a.maxStars, 4);
    expect(a.scores, {'ve_sinh': 3});
    expect(a.note, 'Gọn gàng');
    expect(a.isSaved, isTrue);
  });

  test('phiếu chưa lưu: scores null, updated_at null', () {
    final a = AppraisalModel.fromJson({...appraisalJson(), 'scores': null});
    expect(a.scores, isEmpty);
    expect(a.isSaved, isFalse);
  });

  test('kết quả lưu: {message, appraisal} và phiếu nằm thẳng trong data', () {
    final wrapped = AppraisalSavedModel.fromJson({
      'message': 'Đã lưu thẩm định.',
      'appraisal': appraisalJson(scores: {'ve_sinh': 2}),
    });
    expect(wrapped.message, 'Đã lưu thẩm định.');
    expect(wrapped.appraisal.scores, {'ve_sinh': 2});

    final flat = AppraisalSavedModel.fromJson(
      appraisalJson(scores: {'an_toan': 4}),
    );
    expect(flat.message, AppraisalSavedModel.defaultMessage);
    expect(flat.appraisal.scores, {'an_toan': 4});
  });

  test(
    'slide 23: tiêu chí không áp dụng bị bỏ khỏi điểm và số tiêu chí chấm',
    () {
      final a = AppraisalModel.fromJson({
        'criteria': [
          {'key': 've_sinh', 'label': 'Vệ sinh công trình'},
          {'key': 'mep', 'label': 'Độ nét MEP'},
        ],
        'max_stars': 4,
        'na': ['mep'],
        'scores': {'ve_sinh': 3, 'mep': 4},
        'note': '',
      });
      expect(a.na, {'mep'});
      expect(a.scores, {'ve_sinh': 3});
      expect(a.applicable.map((c) => c.key), ['ve_sinh']);
    },
  );

  test('slide 31: câu mẫu nối vào cuối ghi chú bằng " · "', () {
    expect(appendTip('', 'Bao che đầy đủ', 2000), 'Bao che đầy đủ');
    expect(
      appendTip('Gọn gàng  ', 'Thiếu lưới che', 2000),
      'Gọn gàng · Thiếu lưới che',
    );
    expect(appendTip('abc', 'xyz', 5), 'abc ·');
  });
}
