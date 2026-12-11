import 'dart:async';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/storage/dossier_owner_store.dart';
import 'package:buildmap/features/dossier/customer_report_zalo.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/widgets/dossier_update_message.dart';
import 'package:flutter/foundation.dart';

/// Kết quả bấm "Gửi qua Zalo": [phoneError] hiện dưới ô SĐT, [notice] hiện giữa màn hình.
typedef CustomerReportOutcome = ({String phoneError, String notice});

/// Báo cáo cho khách hàng: CTV gửi cập nhật công trình cho chủ nhà qua Zalo.
/// Zalo không cho điền sẵn lời nhắn: app chép lời nhắn rồi mở chat Zalo theo SĐT chủ nhà, CTV dán vào.
class CustomerReportController extends ChangeNotifier {
  CustomerReportController({
    required this.dossierId,
    required this._load,
    required this._owners,
    required this._open,
    required this._copy,
    this.now = DateTime.now,
  });

  final int dossierId;
  final Future<DossierDetailModel> Function() _load;
  final DossierOwnerStore _owners;
  final ReportUrlOpener _open;
  final ReportClipboard _copy;
  final DateTime Function() now;
  bool _disposed = false;

  DossierDetailModel? detail;
  OwnerContact owner = OwnerContact.empty;

  /// Đã đọc xong chủ nhà lưu trên máy (đọc riêng, không chặn phần xem trước).
  bool ownerLoaded = false;
  bool isLoading = false;
  String error = '';
  bool isSending = false;
  bool sent = false;

  String get address {
    final d = detail;
    if (d == null) return '';
    return d.fields.address.isNotEmpty ? d.fields.address : d.dossier.address;
  }

  String get stage => detail?.fields.stage ?? '';

  Future<void> load() async {
    isLoading = true;
    error = '';
    _notify();
    if (!ownerLoaded) unawaited(_readOwner());
    try {
      detail = await _load();
    } on ApiException catch (e) {
      error = e.message;
    }
    isLoading = false;
    _notify();
  }

  Future<void> _readOwner() async {
    final saved = await _owners.read(dossierId);
    if (!ownerLoaded) owner = saved;
    ownerLoaded = true;
    _notify();
  }

  /// Lời nhắn soạn sẵn theo tên chủ nhà và thông tin công trình.
  String message(String ownerName) => customerReportMessage(
    name: ownerName,
    address: address,
    stage: stage,
    day: now(),
  );

  /// Lưu chủ nhà, chép lời nhắn rồi mở chat Zalo với chủ nhà.
  Future<CustomerReportOutcome> send({
    required String message,
    required String ownerName,
    required String phone,
  }) async {
    final p = zaloPhone(phone);
    if (p == null) {
      return (
        phoneError: phone.trim().isEmpty
            ? 'Nhập SĐT Zalo của chủ nhà.'
            : 'SĐT chưa đúng: số di động 10 số, bắt đầu bằng 0.',
        notice: '',
      );
    }
    final text = message.trim();
    if (text.isEmpty) return (phoneError: '', notice: 'Lời nhắn đang trống.');
    if (isSending) return (phoneError: '', notice: '');
    isSending = true;
    _notify();
    try {
      owner = OwnerContact(name: ownerName.trim(), phone: p);
      ownerLoaded = true;
      unawaited(
        _owners.write(dossierId, owner),
      ); // kho lỗi: vẫn gửi, lần sau nhập lại
      await _copy(text);
      final opened = await _open(zaloChatUri(p));
      sent = sent || opened;
      return (
        phoneError: '',
        notice: opened
            ? 'Đã chép lời nhắn. Trong Zalo, chạm giữ ô nhập tin, chọn Dán rồi gửi.'
            : 'Không mở được Zalo. Lời nhắn đã chép, mở Zalo và gửi cho ${prettyPhone(p)}.',
      );
    } finally {
      isSending = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
