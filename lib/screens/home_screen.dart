import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class HomeScreen extends StatelessWidget {
  final AuthService authService;
  final VoidCallback onNavigateToMap;
  final VoidCallback? onNavigateToAdmin;
  final VoidCallback onNavigateToLogin;

  const HomeScreen({
    super.key,
    required this.authService,
    required this.onNavigateToMap,
    this.onNavigateToAdmin,
    required this.onNavigateToLogin,
  });

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = authService.isLoggedIn;
    final isStaff = authService.isStaff;

    return Scaffold(
      appBar: AppBar(
        title: const Text('GeoBankMuscat'),
        backgroundColor: const Color(0xFFef3e42),
        foregroundColor: Colors.white,
        actions: [
          if (isLoggedIn && isStaff)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              tooltip: 'Admin Panel',
              onPressed: onNavigateToAdmin,
            ),
          if (isLoggedIn)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: () async {
                await authService.logout();
                onNavigateToLogin();
              },
            )
          else
            TextButton.icon(
              icon: const Icon(Icons.login, color: Colors.white),
              label: const Text('Login', style: TextStyle(color: Colors.white)),
              onPressed: onNavigateToLogin,
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Hero Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFef3e42), Color(0xFFc62828)],
                ),
              ),
              child: Column(
                children: [
                  Image.asset('assets/images/logoBank.png', height: 80),
                  const SizedBox(height: 16),
                  const Text(
                    'Bank Muscat Branch Locator',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Find the nearest Bank Muscat branch or ATM\nwith our interactive map',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: onNavigateToMap,
                    icon: const Icon(Icons.map),
                    label: const Text('Open Branch Map'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFFef3e42),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Features Section
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text(
                    'Our Features',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFef3e42),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildFeatureCard(
                    Icons.location_on,
                    'Branch Locator',
                    'Find the nearest branch or ATM using our interactive map with real-time location.',
                  ),
                  const SizedBox(height: 16),
                  _buildFeatureCard(
                    Icons.filter_list,
                    'Smart Filters',
                    'Filter branches by type (Retail, Corporate, Service Center, ATM) and available services.',
                  ),
                  const SizedBox(height: 16),
                  _buildFeatureCard(
                    Icons.access_time,
                    'Working Hours',
                    'View working hours for weekdays and weekends for each branch.',
                  ),
                  const SizedBox(height: 16),
                  _buildFeatureCard(
                    Icons.miscellaneous_services,
                    'Service Details',
                    'See all available banking services at each branch including cash, loans, and more.',
                  ),
                  const SizedBox(height: 16),
                  _buildFeatureCard(
                    Icons.phone,
                    'Contact Info',
                    'Get phone numbers and addresses for direct contact with any branch.',
                  ),
                  const SizedBox(height: 16),
                  _buildFeatureCard(
                    Icons.language,
                    'Bilingual Support',
                    'Full Arabic and English support for branch names and addresses.',
                  ),
                ],
              ),
            ),

            // CTA Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              color: Colors.grey[100],
              child: Column(
                children: [
                  const Text(
                    'Ready to find a branch?',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Use our interactive map to locate the nearest Bank Muscat branch or ATM.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: onNavigateToMap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFef3e42),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                    ),
                    child: const Text('Find Branches'),
                  ),
                ],
              ),
            ),

            // Footer
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              color: const Color(0xFFef3e42),
              child: Column(
                children: [
                  const Text(
                    'GeoBankMuscat',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bank Muscat Branch Locator\n+968 24795555 | info@bankmuscat.com',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard(IconData icon, String title, String description) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFef3e42).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: const Color(0xFFef3e42), size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
