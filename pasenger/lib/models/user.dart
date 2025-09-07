// lib/models/user.dart
class User {
  final String name;
  final String phone;
  final String email;
  final String password; // Only used for registration/login, not stored

  User({
    required this.name,
    required this.phone,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    return {'name': name, 'phone': phone, 'email': email, 'password': password};
  }
}

// For login, you might only need email and password:
class LoginCredentials {
  final String email;
  final String password;

  LoginCredentials({required this.email, required this.password});

  Map<String, dynamic> toJson() {
    return {'email': email, 'password': password};
  }
}
