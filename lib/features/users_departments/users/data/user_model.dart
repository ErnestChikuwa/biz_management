class UserModel {
  final int id;
  final String firstName;
  final String lastName;
  final DateTime dateOfBirth;
  final String idNumber;
  final String phone;
  final String phone2;
  final String department;
  final int position;
  final String username;
  final String? password;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.idNumber,
    required this.phone,
    required this.phone2,
    required this.department,
    required this.position,
    required this.username,
    this.password,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  String get fullName => '$firstName $lastName'.trim();

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      dateOfBirth:
      DateTime.tryParse(json['dateOfBirth']?.toString() ?? '') ??
          DateTime.now(),
      idNumber: json['idNumber']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      phone2: json['phone2']?.toString() ?? '',
      department: json['department']?.toString() ?? '',
      position: int.tryParse(json['position']?.toString() ?? '0') ?? 0,
      username: json['username']?.toString() ?? '',
      password: json['password']?.toString(),
      isActive: json['isActive'] == true,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'dateOfBirth': dateOfBirth.toIso8601String(),
      'idNumber': idNumber,
      'phone': phone,
      'phone2': phone2,
      'department': department,
      'position': position,
      'username': username,
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'dateOfBirth': dateOfBirth.toIso8601String(),
      'idNumber': idNumber,
      'phone': phone,
      'phone2': phone2,
      'department': department,
      'position': position,
      'username': username,
      'password': password ?? '',
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'dateOfBirth': dateOfBirth.toIso8601String(),
      'idNumber': idNumber,
      'phone': phone,
      'phone2': phone2,
      'department': department,
      'position': position,
      'username': username,
      'isActive': isActive,
    };
  }
}