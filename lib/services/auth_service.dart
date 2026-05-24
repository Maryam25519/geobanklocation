import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';

class AuthService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  AppUser? _currentUser;
  bool _isLoading = false;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isStaff => _currentUser?.isStaff ?? false;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id');
    if (userId != null) {
      await _loadUser(userId);
    }
  }

  Future<String?> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _supabase.rpc('verify_password', params: {
        'user_email': email,
        'user_password': password,
      });

      final result = response as Map<String, dynamic>;

      if (result['success'] != true) {
        return result['message'] as String? ?? 'Invalid credentials';
      }

      final userData = result['user'] as Map<String, dynamic>;
      final userId = userData['id'] as int;

      await _loadUser(userId);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('user_id', userId);

      return null; // success
    } catch (e) {
      return 'Login failed: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadUser(int userId) async {
    try {
      // Get user data
      final userData = await _supabase
          .from('users')
          .select()
          .eq('id', userId)
          .single();

      // Get user roles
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

      // Get permissions via roles
      final permissions = <String>[];
      if (roleIds.isNotEmpty) {
        final rolePerms = await _supabase
            .from('role_permissions')
            .select('permission_id, permissions(name)')
            .inFilter('role_id', roleIds);

        for (final rp in rolePerms) {
          final perm = rp['permissions'] as Map<String, dynamic>;
          final permName = perm['name'] as String;
          if (!permissions.contains(permName)) {
            permissions.add(permName);
          }
        }
      }

      _currentUser = AppUser(
        id: userData['id'] as int,
        fullNameEn: userData['full_name_en'] as String?,
        fullNameAr: userData['full_name_ar'] as String?,
        email: userData['email'] as String?,
        isFirstLogin: userData['is_first_login'] as bool? ?? true,
        isVerified: userData['is_verified'] as bool? ?? false,
        isActive: userData['is_active'] as bool? ?? true,
        createdAt: DateTime.parse(userData['created_at'] as String),
        updatedAt: userData['updated_at'] != null
            ? DateTime.parse(userData['updated_at'] as String)
            : null,
        roles: roles,
        permissions: permissions,
        roleIds: roleIds,
      );

      notifyListeners();
    } catch (e) {
      _currentUser = null;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    notifyListeners();
  }
}
