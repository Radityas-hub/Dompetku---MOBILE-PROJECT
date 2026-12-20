import 'transaction_model.dart';

class DetectedNotificationModel {
  final int? id;
  final String appName;
  final String title;
  final String rawMessage;
  final double detectedAmount;
  final String currencyCode;
  final TransactionType detectedType;
  final String suggestedMerchant;
  final DateTime receivedAt;
  final bool isReviewed;

  const DetectedNotificationModel({
    this.id,
    required this.appName,
    required this.title,
    required this.rawMessage,
    required this.detectedAmount,
    this.currencyCode = 'IDR',
    required this.detectedType,
    required this.suggestedMerchant,
    required this.receivedAt,
    this.isReviewed = false,
  });

  DetectedNotificationModel copyWith({
    int? id,
    String? appName,
    String? title,
    String? rawMessage,
    double? detectedAmount,
    String? currencyCode,
    TransactionType? detectedType,
    String? suggestedMerchant,
    DateTime? receivedAt,
    bool? isReviewed,
  }) {
    return DetectedNotificationModel(
      id: id ?? this.id,
      appName: appName ?? this.appName,
      title: title ?? this.title,
      rawMessage: rawMessage ?? this.rawMessage,
      detectedAmount: detectedAmount ?? this.detectedAmount,
      currencyCode: currencyCode ?? this.currencyCode,
      detectedType: detectedType ?? this.detectedType,
      suggestedMerchant: suggestedMerchant ?? this.suggestedMerchant,
      receivedAt: receivedAt ?? this.receivedAt,
      isReviewed: isReviewed ?? this.isReviewed,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'app_name': appName,
      'title': title,
      'raw_message': rawMessage,
      'detected_amount': detectedAmount,
      'currency_code': currencyCode.toUpperCase(),
      'detected_type': detectedType.dbValue,
      'suggested_merchant': suggestedMerchant,
      'received_at': receivedAt.toIso8601String(),
      'is_reviewed': isReviewed ? 1 : 0,
    };
  }

  factory DetectedNotificationModel.fromMap(Map<String, dynamic> map) {
    final reviewedRaw = map['is_reviewed'];
    final reviewed = reviewedRaw is bool ? reviewedRaw : (reviewedRaw as num? ?? 0) == 1;
    return DetectedNotificationModel(
      id: map['id'] as int?,
      appName: map['app_name'] as String? ?? 'Notifikasi',
      title: map['title'] as String? ?? '',
      rawMessage: map['raw_message'] as String? ?? '',
      detectedAmount: (map['detected_amount'] as num).toDouble(),
      currencyCode: (map['currency_code'] as String? ?? 'IDR').toUpperCase(),
      detectedType: TransactionType.fromString(map['detected_type'] as String? ?? 'expense'),
      suggestedMerchant: map['suggested_merchant'] as String? ?? 'Transaksi',
      receivedAt: DateTime.parse(map['received_at'] as String),
      isReviewed: reviewed,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory DetectedNotificationModel.fromJson(Map<String, dynamic> json) =>
      DetectedNotificationModel.fromMap(json);
}
