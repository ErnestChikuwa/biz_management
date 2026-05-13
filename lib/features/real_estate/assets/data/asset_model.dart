class AssetModel {
  final int id;
  final String assetName;
  final double valueAtStart;
  final DateTime dateOfUnleash;
  final int currentTenantId;
  final String currentTenantName;
  final double depreciationPercentage;
  final double expectedMonthlyIncome;
  final String address;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AssetModel({
    required this.id,
    required this.assetName,
    required this.valueAtStart,
    required this.dateOfUnleash,
    required this.currentTenantId,
    required this.currentTenantName,
    required this.depreciationPercentage,
    required this.expectedMonthlyIncome,
    required this.address,
    this.createdAt,
    this.updatedAt,
  });

  factory AssetModel.fromJson(Map<String, dynamic> json) {
    return AssetModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      assetName: json['assetName']?.toString() ?? '',
      valueAtStart:
      double.tryParse(json['valueAtStart']?.toString() ?? '0') ?? 0,
      dateOfUnleash:
      DateTime.tryParse(json['dateOfUnleash']?.toString() ?? '') ??
          DateTime.now(),
      currentTenantId:
      int.tryParse(json['currentTenantId']?.toString() ?? '0') ?? 0,
      currentTenantName: json['currentTenantName']?.toString() ?? '',
      depreciationPercentage:
      double.tryParse(json['depreciationPercentage']?.toString() ?? '0') ??
          0,
      expectedMonthlyIncome:
      double.tryParse(json['expectedMonthlyIncome']?.toString() ?? '0') ??
          0,
      address: json['address']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assetName': assetName,
      'valueAtStart': valueAtStart,
      'dateOfUnleash': dateOfUnleash.toIso8601String(),
      'currentTenantId': currentTenantId,
      'currentTenantName': currentTenantName,
      'depreciationPercentage': depreciationPercentage,
      'expectedMonthlyIncome': expectedMonthlyIncome,
      'address': address,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toCreateUpdateJson() {
    return {
      'assetName': assetName,
      'valueAtStart': valueAtStart,
      'dateOfUnleash': dateOfUnleash.toIso8601String(),
      'currentTenantId': currentTenantId,
      'currentTenantName': currentTenantName,
      'depreciationPercentage': depreciationPercentage,
      'expectedMonthlyIncome': expectedMonthlyIncome,
      'address': address,
    };
  }
}