class ExpenseModel {
  final int id;
  final int userId;
  final String userFirstName;
  final String userLastName;
  final DateTime expenseDate;
  final DateTime? createdAt;
  final double amount;
  final String category;
  final String narration;
  final String notes;
  final String paymentMethod;
  final String department;

  const ExpenseModel({
    required this.id,
    required this.userId,
    required this.userFirstName,
    required this.userLastName,
    required this.expenseDate,
    this.createdAt,
    required this.amount,
    required this.category,
    required this.narration,
    required this.notes,
    required this.paymentMethod,
    required this.department,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      userId: int.tryParse(json['userId']?.toString() ?? '0') ?? 0,
      userFirstName: json['userFirstName']?.toString() ?? '',
      userLastName: json['userLastName']?.toString() ?? '',
      expenseDate:
          DateTime.tryParse(json['expenseDate']?.toString() ?? '') ??
          DateTime.now(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      category: json['category']?.toString() ?? '',
      narration: json['narration']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      paymentMethod: json['paymentMethod']?.toString() ?? '',
      department: json['department']?.toString() ?? '',
    );
  }

  String get userName {
    return '$userFirstName $userLastName'.trim();
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'userId': userId,
      'expenseDate': expenseDate.toIso8601String(),
      'amount': amount,
      'category': category,
      'narration': narration,
      'notes': notes,
      'paymentMethod': paymentMethod,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'expenseDate': expenseDate.toIso8601String(),
      'amount': amount,
      'category': category,
      'narration': narration,
      'notes': notes,
      'paymentMethod': paymentMethod,
    };
  }
}
