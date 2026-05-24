import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/branch.dart';
import '../models/service.dart';
import '../models/user.dart';

class AdminService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ==================== BRANCHES ====================

  Future<List<Branch>> getAllBranches() async {
    final branchData = await _supabase
        .from('branches')
        .select()
        .order('created_at', ascending: false);

    final branches = <Branch>[];
    for (final b in branchData) {
      final branchId = b['id'] as int;
      final bsData = await _supabase
          .from('branch_services')
          .select('service_id, services(id, name)')
          .eq('branch_id', branchId);

      final serviceIds = bsData.map<int>((bs) => bs['service_id'] as int).toList();
      final services = bsData.map<Service>((bs) {
        final svc = bs['services'] as Map<String, dynamic>;
        return Service(id: svc['id'] as int, name: svc['name'] as String, nameAr: '');
      }).toList();

      branches.add(Branch.fromJson(b, services: services, serviceIds: serviceIds));
    }
    return branches;
  }

  Future<int> createBranch(Map<String, dynamic> data, List<int> serviceIds) async {
    final result = await _supabase
        .from('branches')
        .insert({
          'name': data['name'],
          'name_ar': data['name_ar'],
          'type': data['type'],
          'latitude': data['latitude'],
          'longitude': data['longitude'],
          'address': data['address'],
          'address_ar': data['address_ar'],
          'phone': data['phone'],
          'working_hours_weekdays': data['working_hours_weekdays'],
          'working_hours_weekend': data['working_hours_weekend'],
          'image_url': data['image_url'],
          'is_active': true,
        })
        .select('id')
        .single();

    final branchId = result['id'] as int;

    if (serviceIds.isNotEmpty) {
      final bsRows = serviceIds.map((sid) => {
        'branch_id': branchId,
        'service_id': sid,
      }).toList();
      await _supabase.from('branch_services').insert(bsRows);
    }

    return branchId;
  }

  Future<void> updateBranch(int id, Map<String, dynamic> data, List<int> serviceIds) async {
    await _supabase.from('branches').update({
      'name': data['name'],
      'name_ar': data['name_ar'],
      'type': data['type'],
      'latitude': data['latitude'],
      'longitude': data['longitude'],
      'address': data['address'],
      'address_ar': data['address_ar'],
      'phone': data['phone'],
      'working_hours_weekdays': data['working_hours_weekdays'],
      'working_hours_weekend': data['working_hours_weekend'],
      'image_url': data['image_url'],
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);

    // Remove old services
    await _supabase.from('branch_services').delete().eq('branch_id', id);

    // Add new services
    if (serviceIds.isNotEmpty) {
      final bsRows = serviceIds.map((sid) => {
        'branch_id': id,
        'service_id': sid,
      }).toList();
      await _supabase.from('branch_services').insert(bsRows);
    }
  }

  Future<bool> toggleBranch(int id) async {
    final current = await _supabase
        .from('branches')
        .select('is_active')
        .eq('id', id)
        .single();

    final newStatus = !(current['is_active'] as bool);
    await _supabase.from('branches').update({
      'is_active': newStatus,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);

    return newStatus;
  }

  Future<void> deleteBranch(int id) async {
    await _supabase.from('branches').delete().eq('id', id);
  }

  // ==================== BRANCH IMAGES ====================

  String _getMimeType(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }

  Future<String> uploadBranchImage(Uint8List imageBytes, String fileName) async {
    final ext = fileName.split('.').last.toLowerCase();
    final path = 'branch_${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _supabase.storage.from('branch-images').uploadBinary(
      path,
      imageBytes,
      fileOptions: FileOptions(
        contentType: _getMimeType(ext),
        upsert: true,
      ),
    );

    final publicUrl = _supabase.storage.from('branch-images').getPublicUrl(path);
    return publicUrl;
  }

  Future<void> deleteBranchImage(String imageUrl) async {
    try {
      // Extract the file path from the public URL
      final uri = Uri.parse(imageUrl);
      final segments = uri.pathSegments;
      // URL format: .../storage/v1/object/public/branch-images/<filename>
      final bucketIndex = segments.indexOf('branch-images');
      if (bucketIndex >= 0 && bucketIndex < segments.length - 1) {
        final filePath = segments.sublist(bucketIndex + 1).join('/');
        await _supabase.storage.from('branch-images').remove([filePath]);
      }
    } catch (e) {
      // Silently fail on image cleanup - not critical
    }
  }

  // ==================== SERVICES ====================

  Future<List<Service>> getAllServices() async {
    final data = await _supabase
        .from('services')
        .select('*, branch_services(count)')
        .order('created_at', ascending: false);

    return data.map<Service>((s) {
      final countData = s['branch_services'] as List?;
      final count = countData != null && countData.isNotEmpty
          ? (countData[0]['count'] as int? ?? 0)
          : 0;
      return Service(
        id: s['id'] as int,
        name: s['name'] as String,
        nameAr: s['name_ar'] as String,
        description: s['description'] as String?,
        iconClass: s['icon_class'] as String?,
        isActive: s['is_active'] as bool? ?? true,
        createdAt: s['created_at'] != null ? DateTime.parse(s['created_at'] as String) : null,
        branchCount: count,
      );
    }).toList();
  }

  Future<int> createService(Map<String, dynamic> data) async {
    final result = await _supabase
        .from('services')
        .insert({
          'name': data['name'],
          'name_ar': data['name_ar'],
          'description': data['description'],
          'icon_class': data['icon_class'],
          'is_active': true,
        })
        .select('id')
        .single();

    return result['id'] as int;
  }

  Future<void> updateService(int id, Map<String, dynamic> data) async {
    await _supabase.from('services').update({
      'name': data['name'],
      'name_ar': data['name_ar'],
      'description': data['description'],
      'icon_class': data['icon_class'],
    }).eq('id', id);
  }

  Future<bool> toggleService(int id) async {
    final current = await _supabase
        .from('services')
        .select('is_active')
        .eq('id', id)
        .single();

    final newStatus = !(current['is_active'] as bool);
    await _supabase.from('services').update({
      'is_active': newStatus,
    }).eq('id', id);

    return newStatus;
  }

  Future<void> deleteService(int id) async {
    await _supabase.from('services').delete().eq('id', id);
  }

  // ==================== USERS ====================

  Future<List<AppUser>> getAllUsers() async {
    final usersData = await _supabase
        .from('users')
        .select()
        .order('created_at', ascending: false);

    final users = <AppUser>[];
    for (final u in usersData) {
      final userId = u['id'] as int;
      final userRoles = await _supabase
          .from('user_roles')
          .select('role_id, roles(id, name)')
          .eq('user_id', userId);

      final roles = <String>[];
      final roleIds = <int>[];
      for (final ur in userRoles) {
        final role = ur['roles'] as Map<String, dynamic>;
        roles.add(role['name'] as String);
        roleIds.add(role['id'] as int);
      }

      users.add(AppUser(
        id: u['id'] as int,
        fullNameEn: u['full_name_en'] as String?,
        fullNameAr: u['full_name_ar'] as String?,
        email: u['email'] as String?,
        isActive: u['is_active'] as bool? ?? true,
        isVerified: u['is_verified'] as bool? ?? false,
        isFirstLogin: u['is_first_login'] as bool? ?? true,
        createdAt: DateTime.parse(u['created_at'] as String),
        roles: roles,
        roleIds: roleIds,
      ));
    }
    return users;
  }

  Future<List<Role>> getAllRoles() async {
    final data = await _supabase.from('roles').select().order('id');
    return data.map<Role>((r) => Role.fromJson(r)).toList();
  }

  Future<int> createUser(Map<String, dynamic> data, List<int> roleIds) async {
    // Check if email exists
    final existing = await _supabase
        .from('users')
        .select('id')
        .eq('email', data['email'])
        .maybeSingle();

    if (existing != null) {
      throw Exception('Email already exists');
    }

    // Hash password using RPC
    final hashedPassword = await _supabase.rpc('hash_password', params: {
      'plain_password': data['password'],
    });

    final result = await _supabase
        .from('users')
        .insert({
          'full_name_en': data['full_name_en'],
          'full_name_ar': data['full_name_ar'],
          'email': data['email'],
          'password': hashedPassword,
          'is_first_login': true,
          'is_verified': false,
          'is_active': true,
        })
        .select('id')
        .single();

    final userId = result['id'] as int;

    if (roleIds.isNotEmpty) {
      final urRows = roleIds.map((rid) => {
        'user_id': userId,
        'role_id': rid,
      }).toList();
      await _supabase.from('user_roles').insert(urRows);
    }

    return userId;
  }

  Future<void> updateUser(int id, Map<String, dynamic> data, List<int> roleIds) async {
    // Check if email exists for another user
    final existing = await _supabase
        .from('users')
        .select('id')
        .eq('email', data['email'])
        .neq('id', id)
        .maybeSingle();

    if (existing != null) {
      throw Exception('Email already exists');
    }

    final updateData = <String, dynamic>{
      'full_name_en': data['full_name_en'],
      'full_name_ar': data['full_name_ar'],
      'email': data['email'],
      'updated_at': DateTime.now().toIso8601String(),
    };

    // Update password if provided
    if (data['password'] != null && (data['password'] as String).isNotEmpty) {
      final hashedPassword = await _supabase.rpc('hash_password', params: {
        'plain_password': data['password'],
      });
      updateData['password'] = hashedPassword;
    }

    await _supabase.from('users').update(updateData).eq('id', id);

    // Update roles
    await _supabase.from('user_roles').delete().eq('user_id', id);
    if (roleIds.isNotEmpty) {
      final urRows = roleIds.map((rid) => {
        'user_id': id,
        'role_id': rid,
      }).toList();
      await _supabase.from('user_roles').insert(urRows);
    }
  }

  Future<bool> toggleUser(int id) async {
    final current = await _supabase
        .from('users')
        .select('is_active')
        .eq('id', id)
        .single();

    final newStatus = !(current['is_active'] as bool);
    await _supabase.from('users').update({
      'is_active': newStatus,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);

    return newStatus;
  }

  Future<void> deleteUser(int id) async {
    await _supabase.from('users').delete().eq('id', id);
  }

  // ==================== DASHBOARD STATS ====================

  Future<Map<String, int>> getDashboardStats() async {
    final totalBranches = await _supabase.from('branches').select('id');
    final activeBranches = await _supabase.from('branches').select('id').eq('is_active', true);
    final totalServices = await _supabase.from('services').select('id');
    final activeServices = await _supabase.from('services').select('id').eq('is_active', true);
    final totalUsers = await _supabase.from('users').select('id');
    final activeUsers = await _supabase.from('users').select('id').eq('is_active', true);

    return {
      'totalBranches': (totalBranches as List).length,
      'activeBranches': (activeBranches as List).length,
      'totalServices': (totalServices as List).length,
      'activeServices': (activeServices as List).length,
      'totalUsers': (totalUsers as List).length,
      'activeUsers': (activeUsers as List).length,
    };
  }
}
