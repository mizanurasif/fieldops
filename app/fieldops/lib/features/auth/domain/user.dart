import 'package:fieldops/features/auth/domain/role.dart';

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.phone,
    required this.avatarUrl,
  });

  /// Builds a user from the API's JSON, e.g. the `user` in a login response.
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      role: Role.fromJson(json['role'] as String),
      phone: json['phone'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }

  final String id;
  final String name;
  final String email;
  final Role role;
  final String? phone;
  final String? avatarUrl;

  bool get isManager => role == Role.manager;
}
