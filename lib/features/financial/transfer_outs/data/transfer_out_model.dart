class TransferOutModel {
  final int id;
  final String domain;
  final DateTime transferDate;
  final double amount;
  final String destination;
  final String reason;
  final String notes;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TransferOutModel({
    required this.id,
    required this.domain,
    required this.transferDate,
    required this.amount,
    required this.destination,
    required this.reason,
    required this.notes,
    required this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory TransferOutModel.fromJson(Map<String, dynamic> json) {
    return TransferOutModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      domain: json['domain']?.toString() ?? '',
      transferDate:
          DateTime.tryParse(json['transferDate']?.toString() ?? '') ??
          DateTime.now(),
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      destination: json['destination']?.toString() ?? '',
      reason: json['reason']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      createdBy: json['createdBy']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'domain': domain,
      'transferDate': transferDate.toIso8601String(),
      'amount': amount,
      'destination': destination,
      'reason': reason,
      'notes': notes,
      'createdBy': createdBy,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'transferDate': transferDate.toIso8601String(),
      'amount': amount,
      'destination': destination,
      'reason': reason,
      'notes': notes,
    };
  }
}
