import 'package:flutter/foundation.dart';

import '../models/account.dart';

/// Holds who is logged in. In memory only: closing the app logs you out.
class SessionManager extends ChangeNotifier {
  UserAccount? _user;

  UserAccount? get currentUser => _user;
  bool get isLoggedIn => _user != null;

  void start(UserAccount user) {
    _user = user;
    notifyListeners();
  }

  void end() {
    _user = null;
    notifyListeners();
  }
}
