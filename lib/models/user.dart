class AppUser {
  final int id;
  final String? fullNameEn;
  final String? fullNameAr;
  final String? email;
  final bool isFirstLogin;
  final bool isVerified;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<String> roles;
  final List<String> permissions;
  final List<int> roleIds;

  AppUser({
    required this.id,
    this.fullNameEn,
    this.fullNameAr,
    this.email,
    this.isFirstLogin = true,
    this.isVerified = false,
    this.isActive = true,
    required this.createdAt,
    this.updatedAt,
    this.roles = const [],
    this.permissions = const [],
    this.roleIds = const [],
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int,
      fullNameEn: json['full_name_en'] as String?,
      fullNameAr: json['full_name_ar'] as String?,
      email: json['email'] as String?,
      isFirstLogin: json['is_first_login'] as bool? ?? true,
      isVerified: json['is_verified'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  String get displayName => fullNameEn ?? email ?? 'User';

  bool get isAdmin => roles.contains('Admin');
  bool get isStaff => roles.contains('Staff') || roles.contains('Admin');

  bool hasPermission(String permission) => permissions.contains(permission);
}

class Role {
  final int id;
  final String name;

  Role({required this.id, required this.name});

  factory Role.fromJson(Map<String, dynamic> json) {
    return Role(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }
}
