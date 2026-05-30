class TenantModel {
  final int id;
  final String firstName;
  final String lastName;
  final String phone;
  final String email;
  final String idNumber;
  final int currentHouseId;
  final DateTime moveInDate;
  final double monthlyRent;
  final int rentDueDay;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TenantModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.email,
    required this.idNumber,
    required this.currentHouseId,
    required this.moveInDate,
    required this.monthlyRent,
    required this.rentDueDay,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  String get fullName => '$firstName $lastName'.trim();

  factory TenantModel.fromJson(Map<String, dynamic> json) {
    return TenantModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      idNumber: json['idNumber']?.toString() ?? '',
      currentHouseId:
          int.tryParse(json['currentHouseId']?.toString() ?? '0') ?? 0,
      moveInDate:
          DateTime.tryParse(json['moveInDate']?.toString() ?? '') ??
          DateTime.now(),
      monthlyRent: double.tryParse(json['monthlyRent']?.toString() ?? '0') ?? 0,
      rentDueDay: int.tryParse(json['rentDueDay']?.toString() ?? '1') ?? 1,
      status: json['status']?.toString() ?? 'Active',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'email': email,
      'idNumber': idNumber,
      'currentHouseId': currentHouseId,
      'moveInDate': moveInDate.toIso8601String(),
      'monthlyRent': monthlyRent,
      'rentDueDay': rentDueDay,
      'status': status,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'email': email,
      'idNumber': idNumber,
      'currentHouseId': currentHouseId,
      'moveInDate': moveInDate.toIso8601String(),
      'monthlyRent': monthlyRent,
      'rentDueDay': rentDueDay,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'email': email,
      'idNumber': idNumber,
      'currentHouseId': currentHouseId,
      'moveInDate': moveInDate.toIso8601String(),
      'monthlyRent': monthlyRent,
      'rentDueDay': rentDueDay,
      'status': status,
    };
  }
}
