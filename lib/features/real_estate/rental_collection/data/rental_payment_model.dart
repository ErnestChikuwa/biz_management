import '../../assets/data/asset_model.dart';

class RentalPaymentModel {
  final int id;
  final int assetId;
  final DateTime dateOfPayment;
  final DateTime startDateApplicable;
  final DateTime endDateApplicable;
  final int generalMonth;
  final double amountPaid;
  final String paidBy;
  final double expectedAmount;
  final int daysApplicable;
  final double shortfallExcess;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final AssetModel? asset;

  const RentalPaymentModel({
    required this.id,
    required this.assetId,
    required this.dateOfPayment,
    required this.startDateApplicable,
    required this.endDateApplicable,
    required this.generalMonth,
    required this.amountPaid,
    required this.paidBy,
    required this.expectedAmount,
    required this.daysApplicable,
    required this.shortfallExcess,
    this.createdAt,
    this.updatedAt,
    this.asset,
  });

  String get assetName => asset?.assetName ?? 'Asset #$assetId';

  factory RentalPaymentModel.fromJson(Map<String, dynamic> json) {
    return RentalPaymentModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      assetId: int.tryParse(json['assetId']?.toString() ?? '0') ?? 0,
      dateOfPayment:
      DateTime.tryParse(json['dateOfPayment']?.toString() ?? '') ??
          DateTime.now(),
      startDateApplicable:
      DateTime.tryParse(json['startDateApplicable']?.toString() ?? '') ??
          DateTime.now(),
      endDateApplicable:
      DateTime.tryParse(json['endDateApplicable']?.toString() ?? '') ??
          DateTime.now(),
      generalMonth: int.tryParse(json['generalMonth']?.toString() ?? '0') ?? 0,
      amountPaid: double.tryParse(json['amountPaid']?.toString() ?? '0') ?? 0,
      paidBy: json['paidBy']?.toString() ?? '',
      expectedAmount:
      double.tryParse(json['expectedAmount']?.toString() ?? '0') ?? 0,
      daysApplicable:
      int.tryParse(json['daysApplicable']?.toString() ?? '0') ?? 0,
      shortfallExcess:
      double.tryParse(json['shortfallExcess']?.toString() ?? '0') ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      asset: json['asset'] == null
          ? null
          : AssetModel.fromJson(Map<String, dynamic>.from(json['asset'])),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assetId': assetId,
      'dateOfPayment': dateOfPayment.toIso8601String(),
      'startDateApplicable': startDateApplicable.toIso8601String(),
      'endDateApplicable': endDateApplicable.toIso8601String(),
      'generalMonth': generalMonth,
      'amountPaid': amountPaid,
      'paidBy': paidBy,
      'expectedAmount': expectedAmount,
      'daysApplicable': daysApplicable,
      'shortfallExcess': shortfallExcess,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'asset': asset?.toJson(),
    };
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'assetId': assetId,
      'dateOfPayment': dateOfPayment.toIso8601String(),
      'startDateApplicable': startDateApplicable.toIso8601String(),
      'endDateApplicable': endDateApplicable.toIso8601String(),
      'generalMonth': generalMonth,
      'amountPaid': amountPaid,
      'paidBy': paidBy,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'dateOfPayment': dateOfPayment.toIso8601String(),
      'startDateApplicable': startDateApplicable.toIso8601String(),
      'endDateApplicable': endDateApplicable.toIso8601String(),
      'generalMonth': generalMonth,
      'amountPaid': amountPaid,
      'paidBy': paidBy,
    };
  }
}