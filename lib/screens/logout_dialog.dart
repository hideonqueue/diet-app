import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';

/// US20 - Ask first, then log out.
Future<void> confirmLogout(BuildContext context, AuthService auth) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Log out'),
      content: const Text('Log out of your account?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Log out'),
        ),
      ],
    ),
  );
  if (ok == true) auth.logout();
}
