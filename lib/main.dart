import 'dart:async';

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
import 'services/reminder_service.dart';
import 'services/session_manager.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The cryptography_flutter package now switches on the phone's native
  // crypto by itself, so password hashing stays fast without any setup here.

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
      theme: AppTheme.light(),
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
  Timer? _reminderDebounce;

  @override
  void initState() {
    super.initState();
    final reminders = ReminderService.instance;
    reminders.tapped.addListener(_openFromReminder);
    AppDatabase.instance.changes.addListener(_scheduleReminderRefresh);
    // Reminders depend on the plan and today's meals, so rebuild them now
    // and whenever meals, plans or settings change.
    reminders.refresh().then((_) => _openFromReminder());
  }

  @override
  void dispose() {
    _reminderDebounce?.cancel();
    ReminderService.instance.tapped.removeListener(_openFromReminder);
    AppDatabase.instance.changes.removeListener(_scheduleReminderRefresh);
    // Logged out: don't show this user's reminders to the next person.
    ReminderService.instance.cancelAll();
    super.dispose();
  }

  void _scheduleReminderRefresh() {
    _reminderDebounce?.cancel();
    _reminderDebounce = Timer(const Duration(seconds: 1), () {
      if (mounted) ReminderService.instance.refresh();
    });
  }

  /// A tapped reminder opens the Log tab, or the Plan tab for "plan tomorrow".
  void _openFromReminder() {
    final payload = ReminderService.instance.tapped.value;
    if (payload == null || !mounted) return;
    ReminderService.instance.tapped.value = null;
    setState(() => _index = payload == 'plan' ? 1 : 0);
  }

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
          NavigationDestination(
              icon: Icon(Icons.restaurant_outlined),
              selectedIcon: Icon(Icons.restaurant),
              label: 'Today'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Plan'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Reports'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'),
        ],
      ),
    );
  }
}
