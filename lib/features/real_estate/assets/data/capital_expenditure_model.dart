class CapitalExpenditureModel {
  final int id;
  final int assetId;
  final String category;
  final DateTime dateOfCapture;
  final double amount;
  final String reason;
  final String narration;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CapitalExpenditureModel({
    required this.id,
    required this.assetId,
    required this.category,
    required this.dateOfCapture,
    required this.amount,
    required this.reason,
    required this.narration,
    this.createdAt,
    this.updatedAt,
  });

  factory CapitalExpenditureModel.fromJson(Map<String, dynamic> json) {
    return CapitalExpenditureModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      assetId: int.tryParse(json['assetId']?.toString() ?? '0') ?? 0,
      category: json['category']?.toString() ?? '',
      dateOfCapture:
      DateTime.tryParse(json['dateOfCapture']?.toString() ?? '') ??
          DateTime.now(),
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      reason: json['reason']?.toString() ?? '',
      narration: json['narration']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assetId': assetId,
      'category': category,
      'dateOfCapture': dateOfCapture.toIso8601String(),
      'amount': amount,
      'reason': reason,
      'narration': narration,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toCreateUpdateJson() {
    return {
      'assetId': assetId,
      'category': category,
      'dateOfCapture': dateOfCapture.toIso8601String(),
      'amount': amount,
      'reason': reason,
      'narration': narration,
    };
  }
}