import 'service.dart';

enum BranchType {
  retail(1, 'Retail Branch'),
  corporate(2, 'Corporate Branch'),
  serviceCenter(3, 'Service Center'),
  atm(4, 'ATM');

  final int value;
  final String displayName;
  const BranchType(this.value, this.displayName);

  static BranchType fromValue(int value) {
    return BranchType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => BranchType.retail,
    );
  }
}

class Branch {
  final int id;
  final String name;
  final String nameAr;
  final BranchType type;
  final double latitude;
  final double longitude;
  final String address;
  final String? addressAr;
  final String? phone;
  final String? workingHoursWeekdays;
  final String? workingHoursWeekend;
  final bool isActive;
  final String? imageUrl;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<Service> services;
  final List<int> serviceIds;

  Branch({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.address,
    this.addressAr,
    this.phone,
    this.workingHoursWeekdays,
    this.workingHoursWeekend,
    this.isActive = true,
    this.imageUrl,
    required this.createdAt,
    this.updatedAt,
    this.services = const [],
    this.serviceIds = const [],
  });

  factory Branch.fromJson(Map<String, dynamic> json, {List<Service>? services, List<int>? serviceIds}) {
    return Branch(
      id: json['id'] as int,
      name: json['name'] as String,
      nameAr: json['name_ar'] as String,
      type: BranchType.fromValue(json['type'] as int),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      address: json['address'] as String,
      addressAr: json['address_ar'] as String?,
      phone: json['phone'] as String?,
      workingHoursWeekdays: json['working_hours_weekdays'] as String?,
      workingHoursWeekend: json['working_hours_weekend'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      imageUrl: json['image_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String) : null,
      services: services ?? [],
      serviceIds: serviceIds ?? [],
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'name': name,
      'name_ar': nameAr,
      'type': type.value,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'address_ar': addressAr,
      'phone': phone,
      'working_hours_weekdays': workingHoursWeekdays,
      'working_hours_weekend': workingHoursWeekend,
      'is_active': isActive,
      'image_url': imageUrl,
    };
  }
}
