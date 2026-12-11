import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/utils/json_reader.dart';

/// Chuỗi của [key], thiếu hoặc sai kiểu thì rỗng.
String _text(Json json, String key) {
  final value = json[key];
  return value is String ? value : '';
}

/// Mã phiếu chi như app Vua Thầu: 3 → "PC-00003".
String payoutCode(int id) => 'PC-${id.toString().padLeft(5, '0')}';

class PayoutModel {
  const PayoutModel({
    required this.id,
    required this.createdAt,
    required this.ref,
    required this.dossierCount,
    required this.total,
    this.bank = '',
    this.byName = '',
    this.hasReceipt = false,
    this.receiptVersion = '',
  });

  factory PayoutModel.fromJson(Json json) => PayoutModel(
    id: json.integer('id'),
    createdAt: json.time('created_at'),
    ref: json.str('ref'),
    dossierCount: json.integer('house_count'),
    total: json.integer('total'),
    bank: _text(json, 'ctv_bank'),
    byName: _text(json, 'by_name'),
    hasReceipt: json['has_receipt'] == true,
    receiptVersion: _text(json, 'receipt_version'),
  );

  final int id;
  String get code => payoutCode(id);

  /// Tài khoản nhận (`ctv_bank`), kế toán chuyển (`by_name`).
  final String bank;
  final String byName;

  /// Kế toán đã gửi ảnh biên lai; [receiptVersion] đổi khi gửi lại ảnh.
  final bool hasReceipt;
  final String receiptVersion;
  final DateTime createdAt;
  final String ref;
  final int dossierCount;
  final int total;
}

/// Thưởng (> 0) hoặc trừ (< 0).
class AdjustmentModel {
  const AdjustmentModel({
    required this.id,
    required this.amount,
    required this.note,
    required this.createdAt,
  });

  factory AdjustmentModel.fromJson(Json json) => AdjustmentModel(
    id: json.integer('id'),
    amount: json.integer('amount'),
    note: json.str('note'),
    createdAt: json.time('created_at'),
  );

  final int id;
  final int amount;
  final String note;
  final DateTime createdAt;
}

class IncomeModel {
  const IncomeModel({
    required this.money,
    required this.bank,
    required this.payouts,
    required this.adjustments,
    this.userBank = '',
  });

  factory IncomeModel.fromJson(Json json) {
    return IncomeModel(
      money: MoneyModel.fromJson(json.object('money')),
      bank: BankModel.fromJsonOrNull(json.objectOrNull('bank')),
      userBank: _text(json, 'user_bank'),
      payouts: json.listOf('pays', PayoutModel.fromJson),
      adjustments: json.listOf('adjustments', AdjustmentModel.fromJson),
    );
  }

  final MoneyModel money;
  final BankModel? bank;
  final List<PayoutModel> payouts;
  final List<AdjustmentModel> adjustments;

  /// Tài khoản cũ lưu dạng chữ tự do (chưa tách 3 ô).
  final String userBank;
}

/// Hồ sơ đã trả trong một phiếu chi.
class PaidDossierModel {
  const PaidDossierModel({
    required this.id,
    required this.code,
    required this.address,
    required this.amount,
    this.coverId,
    this.photosTotal,
    this.photosValid = 0,
  });

  factory PaidDossierModel.fromJson(Json json) {
    final id = json.integer('id');
    return PaidDossierModel(
      id: id,
      code: dossierCode(id),
      address: json.str('address'),
      amount: json.integer('amount'),
      coverId: json.intOrNull('cover_id'),
      photosTotal: json.intOrNull('photos_total'),
      photosValid: json.intOrNull('photos_valid') ?? 0,
    );
  }

  final int? coverId;

  /// Số ảnh của hồ sơ; null khi máy chủ không gửi.
  final int? photosTotal;
  final int photosValid;

  final int id;
  final String code;
  final String address;
  final int amount;
}

class PayoutDetailModel {
  const PayoutDetailModel({
    required this.payout,
    required this.dossiers,
    required this.adjustments,
    required this.total,
  });

  factory PayoutDetailModel.fromJson(Json json) {
    final payout = PayoutModel.fromJson(json.object('batch'));
    return PayoutDetailModel(
      payout: payout,
      dossiers: json.listOf('rows', PaidDossierModel.fromJson),
      adjustments: json.listOf('adjustments', AdjustmentModel.fromJson),
      total: json.intOrNull('total') ?? payout.total,
    );
  }

  final PayoutModel payout;

  /// Tổng `total` máy chủ tính lại cho riêng CTV này (hồ sơ + thưởng, trừ của
  /// mình); khác `batch.total` khi phiếu chi gộp nhiều người.
  final int total;
  final List<PaidDossierModel> dossiers;
  final List<AdjustmentModel> adjustments;
}
