import 'package:material_ui/material_ui.dart';

import '../models/account.dart';
import '../services/auth_service.dart';
import '../services/session_manager.dart';
import 'admin_home_screen.dart';
import 'login_screen.dart';

/// Shows the login screen when nobody is signed in. Once someone is, shows
/// the admin screen for admins, or [userHome] for everyone else.
class AppRoot extends StatelessWidget {
  const AppRoot({
    super.key,
    required this.auth,
    required this.session,
    required this.userHome,
  });

  final AuthService auth;
  final SessionManager session;

  /// Builds the normal app (log / reports / profile) for a signed-in user.
  final Widget Function(UserAccount user) userHome;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final user = session.currentUser;
        if (user == null) return LoginScreen(auth: auth);
        // The key makes sure no screen state survives a change of user.
        if (user.isAdmin) {
          return AdminHomeScreen(key: ValueKey(user.id), auth: auth, user: user);
        }
        return KeyedSubtree(key: ValueKey(user.id), child: userHome(user));
      },
    );
  }
}
