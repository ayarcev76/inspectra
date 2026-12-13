/// Пользователь системы (инспектор/администратор и т.д.).
class User {
  User({
    required this.id,
    required this.email,
    required this.fullName,
    this.roles = const [],
    this.scopeLevel = 'department',
    this.organizationId,
    this.enterpriseId,
    this.isActive = true,
  });

  final String id;
  final String email;
  final String fullName;
  final List<String> roles;
  final String scopeLevel;
  final String? organizationId;
  final String? enterpriseId;
  final bool isActive;

  bool get isAdmin => roles.contains('admin');

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] ?? json['sub'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['email'] ?? '').toString(),
      roles:
          (json['roles'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      scopeLevel: (json['scope_level'] ?? 'department').toString(),
      organizationId: json['organization_id']?.toString(),
      enterpriseId: json['enterprise_id']?.toString(),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'full_name': fullName,
        'roles': roles,
        'scope_level': scopeLevel,
        'organization_id': organizationId,
        'enterprise_id': enterpriseId,
        'is_active': isActive,
      };
}
