import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/map_screen.dart';
import 'screens/admin/dashboard_screen.dart';
import 'screens/admin/branches_screen.dart';
import 'screens/admin/services_screen.dart';
import 'screens/admin/users_screen.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
//todo change the url and anon key to your own supabase project
  await Supabase.initialize(
    url: 'https://kjzrkvfdatmooyeomkli.supabase.co',
    anonKey: 'sb_publishable_Io6buwTGUvqx9vSnOHpPAQ_4aO0uXdR',
  );

  final authService = AuthService();
  await authService.init();

  runApp(GeoBankMuscatApp(authService: authService));
}

class GeoBankMuscatApp extends StatefulWidget {
  final AuthService authService;

  const GeoBankMuscatApp({super.key, required this.authService});

  @override
  State<GeoBankMuscatApp> createState() => _GeoBankMuscatAppState();
}

class _GeoBankMuscatAppState extends State<GeoBankMuscatApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  bool _showSplash = true;

  NavigatorState get _navigator => _navigatorKey.currentState!;

  @override
  void initState() {
    super.initState();
    widget.authService.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    widget.authService.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: SplashScreen(
          onComplete: () => setState(() => _showSplash = false),
        ),
      );
    }

    return MaterialApp(
      title: 'GeoBankMuscat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFef3e42),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
        ),
      ),
      navigatorKey: _navigatorKey,
      initialRoute: '/',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/':
            return MaterialPageRoute(
              builder: (_) => HomeScreen(
                authService: widget.authService,
                onNavigateToMap: () => _navigator.pushNamed('/map'),
                onNavigateToAdmin: () => _navigator.pushNamed('/admin'),
                onNavigateToLogin: () {
                  if (widget.authService.isLoggedIn) {
                    _navigator.pushReplacementNamed('/');
                  } else {
                    _navigator.pushNamed('/login');
                  }
                },
              ),
            );
          case '/login':
            return MaterialPageRoute(
              builder: (_) => LoginScreen(
                authService: widget.authService,
                onLoginSuccess: () {
                  _navigator.pushReplacementNamed('/');
                },
              ),
            );
          case '/map':
            return MaterialPageRoute(
              builder: (_) => const MapScreen(),
            );
          case '/admin':
            if (!widget.authService.isStaff) {
              return MaterialPageRoute(
                builder: (_) => const _ForbiddenScreen(),
              );
            }
            return MaterialPageRoute(
              builder: (_) => AdminDashboardScreen(
                authService: widget.authService,
                onNavigateBranches: () => _navigator.pushNamed('/admin/branches'),
                onNavigateServices: () => _navigator.pushNamed('/admin/services'),
                onNavigateUsers: widget.authService.isAdmin
                    ? () => _navigator.pushNamed('/admin/users')
                    : null,
                onLogout: () async {
                  await widget.authService.logout();
                  _navigator.pushNamedAndRemoveUntil('/', (route) => false);
                },
              ),
            );
          case '/admin/branches':
            if (!widget.authService.isStaff) {
              return MaterialPageRoute(builder: (_) => const _ForbiddenScreen());
            }
            return MaterialPageRoute(
              builder: (_) => AdminBranchesScreen(isAdmin: widget.authService.isAdmin),
            );
          case '/admin/services':
            if (!widget.authService.isStaff) {
              return MaterialPageRoute(builder: (_) => const _ForbiddenScreen());
            }
            return MaterialPageRoute(
              builder: (_) => AdminServicesScreen(isAdmin: widget.authService.isAdmin),
            );
          case '/admin/users':
            if (!widget.authService.isAdmin) {
              return MaterialPageRoute(builder: (_) => const _ForbiddenScreen());
            }
            return MaterialPageRoute(
              builder: (_) => const AdminUsersScreen(),
            );
          default:
            return MaterialPageRoute(builder: (_) => const _NotFoundScreen());
        }
      },
    );
  }
}

class _ForbiddenScreen extends StatelessWidget {
  const _ForbiddenScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Access Denied')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.block, size: 80, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              '403 - Forbidden',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('You do not have permission to access this page.'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (r) => false),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Not Found')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              '404 - Not Found',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('The page you are looking for does not exist.'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (r) => false),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    );
  }
}
