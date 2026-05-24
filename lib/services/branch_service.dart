import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/branch.dart';
import '../models/service.dart';

class BranchService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Branch>> getActiveBranches() async {
    final branchData = await _supabase
        .from('branches')
        .select()
        .eq('is_active', true)
        .order('created_at');

    final branches = <Branch>[];
    for (final b in branchData) {
      final branchId = b['id'] as int;

      // Get services for this branch
      final bsData = await _supabase
          .from('branch_services')
          .select('service_id, services(id, name, name_ar, icon_class, is_active)')
          .eq('branch_id', branchId);

      final services = <Service>[];
      for (final bs in bsData) {
        final svc = bs['services'] as Map<String, dynamic>;
        if (svc['is_active'] == true) {
          services.add(Service.fromJson(svc));
        }
      }

      branches.add(Branch.fromJson(b, services: services));
    }
    return branches;
  }

  Future<Branch?> getBranchById(int id) async {
    final data = await _supabase
        .from('branches')
        .select()
        .eq('id', id)
        .eq('is_active', true)
        .maybeSingle();

    if (data == null) return null;

    final bsData = await _supabase
        .from('branch_services')
        .select('service_id, services(id, name, name_ar, icon_class, is_active)')
        .eq('branch_id', id);

    final services = <Service>[];
    for (final bs in bsData) {
      final svc = bs['services'] as Map<String, dynamic>;
      if (svc['is_active'] == true) {
        services.add(Service.fromJson(svc));
      }
    }

    return Branch.fromJson(data, services: services);
  }

  Future<List<Service>> getActiveServices() async {
    final data = await _supabase
        .from('services')
        .select()
        .eq('is_active', true)
        .order('name');

    return data.map<Service>((s) => Service.fromJson(s)).toList();
  }

  Future<List<BranchType>> getBranchTypes() async {
    return BranchType.values;
  }
}
