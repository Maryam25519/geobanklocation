class Service {
  final int id;
  final String name;
  final String nameAr;
  final String? description;
  final String? iconClass;
  final bool isActive;
  final DateTime? createdAt;
  final int? branchCount;

  Service({
    required this.id,
    required this.name,
    required this.nameAr,
    this.description,
    this.iconClass,
    this.isActive = true,
    this.createdAt,
    this.branchCount,
  });

  factory Service.fromJson(Map<String, dynamic> json) {
    return Service(
      id: json['id'] as int,
      name: json['name'] as String,
      nameAr: json['name_ar'] as String,
      description: json['description'] as String?,
      iconClass: json['icon_class'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : null,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'name': name,
      'name_ar': nameAr,
      'description': description,
      'icon_class': iconClass,
      'is_active': isActive,
    };
  }
}
