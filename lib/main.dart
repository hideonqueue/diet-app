import 'package:cryptography_flutter/cryptography_flutter.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import 'data/app_database.dart';
import 'data/user_repository.dart';
import 'dev_seed.dart';
import 'models/account.dart';
import 'screens/app_root.dart';
import 'screens/intro_screen.dart';
import 'screens/log_meal_screen.dart';
import 'screens/meal_planning_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/reports_screen.dart';
import 'services/auth_service.dart';
import 'services/password_hasher.dart';
import 'services/session_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Use the phone's native crypto for password hashing. Without this the
  // 600,000-round hash runs in plain Dart and is far too slow on a phone.
  FlutterCryptography.enable();

  final db = AppDatabase.instance;
  final users = UserRepository(db);

  // Fewer rounds in debug so emulator logins stay quick. Release builds use
  // the full count. The count is stored with every hash.
  final hasher = PasswordHasher(iterations: kDebugMode ? 10000 : 600000);
  if (kDebugMode) await seedDemoAccounts(users, hasher);

  final session = SessionManager();
  final auth = AuthService(users, hasher, session, db);

  runApp(DietApp(auth: auth, session: session));
}

class DietApp extends StatelessWidget {
  const DietApp({super.key, required this.auth, required this.session});

  final AuthService auth;
  final SessionManager session;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Diet & Nutrition',
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: IntroScreen(
        next: AppRoot(
          auth: auth,
          session: session,
          userHome: (user) => HomeShell(auth: auth, user: user),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.auth, required this.user});

  final AuthService auth;
  final UserAccount user;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          LogMealScreen(user: widget.user),
          const MealPlanningScreen(),
          const ReportsScreen(),
          ProfileScreen(auth: widget.auth, user: widget.user),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.restaurant), label: 'Log'),
          NavigationDestination(icon: Icon(Icons.calendar_month), label: 'Plan'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
