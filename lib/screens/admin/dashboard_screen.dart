import 'package:flutter/material.dart';
import '../../services/admin_service.dart';
import '../../services/auth_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  final AuthService authService;
  final VoidCallback onNavigateBranches;
  final VoidCallback onNavigateServices;
  final VoidCallback? onNavigateUsers;
  final VoidCallback onLogout;

  const AdminDashboardScreen({
    super.key,
    required this.authService,
    required this.onNavigateBranches,
    required this.onNavigateServices,
    this.onNavigateUsers,
    required this.onLogout,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final AdminService _adminService = AdminService();
  Map<String, int> _stats = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final stats = await _adminService.getDashboardStats();
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authService.currentUser;
    final isAdmin = widget.authService.isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: const Color(0xFFef3e42),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadStats();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome
                    Text(
                      'Welcome, ${user?.displayName ?? "Admin"}',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Roles: ${user?.roles.join(", ") ?? "N/A"}',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 24),

                    // Stats Grid
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.5,
                      children: [
                        _buildStatCard(
                          'Total Branches',
                          _stats['totalBranches'] ?? 0,
                          Icons.account_balance,
                          Colors.blue,
                        ),
                        _buildStatCard(
                          'Active Branches',
                          _stats['activeBranches'] ?? 0,
                          Icons.check_circle,
                          Colors.green,
                        ),
                        _buildStatCard(
                          'Total Services',
                          _stats['totalServices'] ?? 0,
                          Icons.miscellaneous_services,
                          Colors.purple,
                        ),
                        _buildStatCard(
                          'Active Services',
                          _stats['activeServices'] ?? 0,
                          Icons.verified,
                          Colors.teal,
                        ),
                        _buildStatCard(
                          'Total Users',
                          _stats['totalUsers'] ?? 0,
                          Icons.people,
                          Colors.orange,
                        ),
                        _buildStatCard(
                          'Active Users',
                          _stats['activeUsers'] ?? 0,
                          Icons.person_pin,
                          Colors.indigo,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Quick Actions
                    const Text(
                      'Quick Actions',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    _buildActionTile(
                      Icons.account_balance,
                      'Manage Branches',
                      'Add, edit, and manage branch locations',
                      widget.onNavigateBranches,
                    ),
                    _buildActionTile(
                      Icons.miscellaneous_services,
                      'Manage Services',
                      'Configure available banking services',
                      widget.onNavigateServices,
                    ),
                    if (isAdmin && widget.onNavigateUsers != null)
                      _buildActionTile(
                        Icons.people,
                        'Manage Users',
                        'Add, edit, and manage user accounts',
                        widget.onNavigateUsers!,
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard(String title, int value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 28),
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            Text(
              title,
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFef3e42).withValues(alpha: 0.1),
          child: Icon(icon, color: const Color(0xFFef3e42)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
