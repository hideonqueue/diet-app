import 'package:material_ui/material_ui.dart';

import '../models/account.dart';
import '../services/auth_service.dart';
import 'logout_dialog.dart';

/// Placeholder home for Admin accounts. Admins only use admin tools, not the
/// food diary. Add the real tools (user list, suspend account, food data)
/// here as those user stories are built.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key, required this.auth, required this.user});

  final AuthService auth;
  final UserAccount user;

  void _comingSoon(BuildContext context, String name) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$name: coming soon')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin home'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => confirmLogout(context, auth),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Welcome, ${user.displayName}',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Chip(label: Text(user.role.label)),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Manage users'),
              onTap: () => _comingSoon(context, 'Manage users'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.restaurant_menu),
              title: const Text('Manage food data'),
              onTap: () => _comingSoon(context, 'Manage food data'),
            ),
          ),
        ],
      ),
    );
  }
}
