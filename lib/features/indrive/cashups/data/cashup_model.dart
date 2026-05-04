class CashUpModel {
  final int id;
  final int userId;
  final int vehicleId;
  final String driverFirstName;
  final String driverLastName;
  final DateTime? dateOfCashUp;
  final double amount;
  final DateTime startDate;
  final DateTime endDate;
  final double excessDeficit;
  final String paymentMethod;
  final String currency;
  final String notes;
  final DateTime? createdAt;

  const CashUpModel({
    required this.id,
    required this.userId,
    required this.vehicleId,
    required this.driverFirstName,
    required this.driverLastName,
    this.dateOfCashUp,
    required this.amount,
    required this.startDate,
    required this.endDate,
    required this.excessDeficit,
    required this.paymentMethod,
    required this.currency,
    required this.notes,
    this.createdAt,
  });

  String get driverName {
    final name = '$driverFirstName $driverLastName'.trim();
    return name.isEmpty ? 'Unknown Driver' : name;
  }

  factory CashUpModel.fromJson(Map<String, dynamic> json) {
    return CashUpModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      userId: int.tryParse(json['userId']?.toString() ?? '0') ?? 0,
      vehicleId: int.tryParse(json['vehicleId']?.toString() ?? '0') ?? 0,
      driverFirstName: json['driverFirstName']?.toString() ?? '',
      driverLastName: json['driverLastName']?.toString() ?? '',
      dateOfCashUp: DateTime.tryParse(json['dateOfCashUp']?.toString() ?? ''),
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      startDate: DateTime.tryParse(json['startDate']?.toString() ?? '') ??
          DateTime.now(),
      endDate:
      DateTime.tryParse(json['endDate']?.toString() ?? '') ?? DateTime.now(),
      excessDeficit:
      double.tryParse(json['excessDeficit']?.toString() ?? '0') ?? 0,
      paymentMethod: json['paymentMethod']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'USD',
      notes: json['notes']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'vehicleId': vehicleId,
      'driverFirstName': driverFirstName,
      'driverLastName': driverLastName,
      'dateOfCashUp': dateOfCashUp?.toIso8601String(),
      'amount': amount,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'excessDeficit': excessDeficit,
      'paymentMethod': paymentMethod,
      'currency': currency,
      'notes': notes,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'userId': userId,
      'amount': amount,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'paymentMethod': paymentMethod,
      'currency': currency,
      'notes': notes,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'amount': amount,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'paymentMethod': paymentMethod,
      'currency': currency,
      'notes': notes,
    };
  }
}