class VehicleModel {
  final int id;
  final String name;
  final String model;
  final String make;
  final double fuelConsumption;
  final DateTime dateOfPurchase;
  final double purchasePrice;
  final int milageUponPurchase;
  final double depreciationRate;
  final String numberPlate;
  final double customDepreciationAmount;
  final double expectedIncomePerDay;
  final DateTime? createdAt;

  const VehicleModel({
    required this.id,
    required this.name,
    required this.model,
    required this.make,
    required this.fuelConsumption,
    required this.dateOfPurchase,
    required this.purchasePrice,
    required this.milageUponPurchase,
    required this.depreciationRate,
    required this.numberPlate,
    required this.customDepreciationAmount,
    required this.expectedIncomePerDay,
    this.createdAt,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      make: json['make']?.toString() ?? '',
      fuelConsumption:
          double.tryParse(json['fuelConsumption']?.toString() ?? '0') ?? 0,
      dateOfPurchase:
          DateTime.tryParse(json['dateOfPurchase']?.toString() ?? '') ??
          DateTime.now(),
      purchasePrice:
          double.tryParse(json['purchasePrice']?.toString() ?? '0') ?? 0,
      milageUponPurchase:
          int.tryParse(json['milageUponPurchase']?.toString() ?? '0') ?? 0,
      depreciationRate:
          double.tryParse(json['depreciationRate']?.toString() ?? '0') ?? 0,
      numberPlate: json['numberPlate']?.toString() ?? '',
      customDepreciationAmount:
          double.tryParse(
            json['customDepreciationAmount']?.toString() ?? '0',
          ) ??
          0,
      expectedIncomePerDay:
          double.tryParse(json['expectedIncomePerDay']?.toString() ?? '0') ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'model': model,
      'make': make,
      'fuelConsumption': fuelConsumption,
      'dateOfPurchase': dateOfPurchase.toIso8601String(),
      'purchasePrice': purchasePrice,
      'milageUponPurchase': milageUponPurchase,
      'depreciationRate': depreciationRate,
      'numberPlate': numberPlate,
      'customDepreciationAmount': customDepreciationAmount,
      'expectedIncomePerDay': expectedIncomePerDay,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toCreateJson() {
    return {
      "name": name,
      "model": model,
      "make": make,
      "fuelConsumption": fuelConsumption,
      "dateOfPurchase": dateOfPurchase.toIso8601String(),
      "purchasePrice": purchasePrice,
      "milageUponPurchase": milageUponPurchase,
      "depreciationRate": depreciationRate,
      "numberPlate": numberPlate,
      "customDepreciationAmount": customDepreciationAmount,
      "expectedIncomePerDay": expectedIncomePerDay,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'name': name,
      'model': model,
      'make': make,
      'fuelConsumption': fuelConsumption,
      'dateOfPurchase': dateOfPurchase.toIso8601String(),
      'purchasePrice': purchasePrice,
      'milageUponPurchase': milageUponPurchase,
      'depreciationRate': depreciationRate,
      'numberPlate': numberPlate,
      'customDepreciationAmount': customDepreciationAmount,
      'expectedIncomePerDay': expectedIncomePerDay,
    };
  }

  VehicleModel copyWith({
    int? id,
    String? name,
    String? model,
    String? make,
    double? fuelConsumption,
    DateTime? dateOfPurchase,
    double? purchasePrice,
    int? milageUponPurchase,
    double? depreciationRate,
    String? numberPlate,
    double? customDepreciationAmount,
    double? expectedIncomePerDay,
    DateTime? createdAt,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      name: name ?? this.name,
      model: model ?? this.model,
      make: make ?? this.make,
      fuelConsumption: fuelConsumption ?? this.fuelConsumption,
      dateOfPurchase: dateOfPurchase ?? this.dateOfPurchase,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      milageUponPurchase: milageUponPurchase ?? this.milageUponPurchase,
      depreciationRate: depreciationRate ?? this.depreciationRate,
      numberPlate: numberPlate ?? this.numberPlate,
      customDepreciationAmount:
          customDepreciationAmount ?? this.customDepreciationAmount,
      expectedIncomePerDay: expectedIncomePerDay ?? this.expectedIncomePerDay,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
