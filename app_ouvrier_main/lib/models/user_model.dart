// lib/models/user_model.dart
class UserModel {
  final int id;
  final String username;
  final String email;
  final String? fullName;
  final String? employeeId;
  final String? department;
  final String role;
  final bool isActive;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    this.fullName,
    this.employeeId,
    this.department,
    required this.role,
    required this.isActive,
    required this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      username: json['username'],
      email: json['email'],
      fullName: json['full_name'],
      employeeId: json['employee_id'],
      department: json['department'],
      role: json['role'],
      isActive: json['is_active'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'email': email,
    'full_name': fullName,
    'employee_id': employeeId,
    'department': department,
    'role': role,
    'is_active': isActive,
    'created_at': createdAt.toIso8601String(),
  };
}
