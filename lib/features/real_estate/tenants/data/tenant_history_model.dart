class TenantHistoryModel {
  final int id;
  final int tenantId;
  final String tenantFirstName;
  final String tenantLastName;
  final int assetId;
  final String assetName;
  final DateTime moveInDate;
  final DateTime? moveOutDate;
  final double monthlyRent;
  final String reason;
  final DateTime? createdAt;

  const TenantHistoryModel({
    required this.id,
    required this.tenantId,
    required this.tenantFirstName,
    required this.tenantLastName,
    required this.assetId,
    required this.assetName,
    required this.moveInDate,
    this.moveOutDate,
    required this.monthlyRent,
    required this.reason,
    this.createdAt,
  });

  String get tenantName => '$tenantFirstName $tenantLastName'.trim();

  factory TenantHistoryModel.fromJson(Map<String, dynamic> json) {
    return TenantHistoryModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      tenantId: int.tryParse(json['tenantId']?.toString() ?? '0') ?? 0,
      tenantFirstName: json['tenantFirstName']?.toString() ?? '',
      tenantLastName: json['tenantLastName']?.toString() ?? '',
      assetId: int.tryParse(json['assetId']?.toString() ?? '0') ?? 0,
      assetName: json['assetName']?.toString() ?? '',
      moveInDate:
      DateTime.tryParse(json['moveInDate']?.toString() ?? '') ??
          DateTime.now(),
      moveOutDate: DateTime.tryParse(json['moveOutDate']?.toString() ?? ''),
      monthlyRent:
      double.tryParse(json['monthlyRent']?.toString() ?? '0') ?? 0,
      reason: json['reason']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}