class User {
  final String id;
  final String email;
  final String? fullName;
  final List<String> roles;
  final bool? isActive;

  User({
    required this.id,
    required this.email,
    this.fullName,
    required this.roles,
    this.isActive,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      fullName: json['full_name'],
      roles: List<String>.from(json['roles'] ?? []),
      isActive: json['is_active'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'roles': roles,
      'is_active': isActive,
    };
  }
}

class AuthTokens {
  final String accessToken;
  final String refreshToken;
  final User? user;

  AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    this.user,
  });

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      accessToken: json['access_token'] ?? '',
      refreshToken: json['refresh_token'] ?? '',
      user: json['user'] != null ? User.fromJson(json['user']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'user': user?.toJson(),
    };
  }
}
