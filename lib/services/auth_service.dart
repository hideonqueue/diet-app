import '../data/app_database.dart';
import '../data/user_repository.dart';
import '../models/account.dart';
import 'password_hasher.dart';
import 'session_manager.dart';

class RegisterResult {
  /// Field name -> message. Keys: displayName, email, password,
  /// confirmPassword, terms.
  final Map<String, String> errors;
  const RegisterResult(this.errors);
  bool get ok => errors.isEmpty;
}

class LoginResult {
  final UserAccount? user;
  final String? error;
  const LoginResult.success(UserAccount this.user) : error = null;
  const LoginResult.failure(String this.error) : user = null;
  bool get ok => user != null;
}

/// US01 register, US02 login, US20 logout.
class AuthService {
  AuthService(this.users, this.hasher, this.session, this.database);

  final UserRepository users;
  final PasswordHasher hasher;
  final SessionManager session;
  final AppDatabase database;

  static const minPasswordLength = 8;
  static const invalidCredentials = 'Invalid credentials, please try again.';
  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  String? _dummyHash;

  static String normaliseEmail(String email) => email.trim().toLowerCase();

  /// New accounts are always Normal Users. Premium and Admin are granted
  /// elsewhere (membership / admin tools), never by self-registration.
  Future<RegisterResult> register({
    required String displayName,
    required String email,
    required String password,
    required String confirmPassword,
    required bool acceptedTerms,
  }) async {
    final errors = <String, String>{};
    final name = displayName.trim();
    final mail = normaliseEmail(email);

    if (name.isEmpty) errors['displayName'] = 'Please enter a display name.';
    if (!_emailRe.hasMatch(mail)) {
      errors['email'] = 'Please enter a valid email address.';
    }
    if (password.length < minPasswordLength ||
        !RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'\d').hasMatch(password)) {
      errors['password'] =
          'Use at least $minPasswordLength characters, with a letter and a number.';
    }
    if (confirmPassword != password) {
      errors['confirmPassword'] = 'Passwords do not match.';
    }
    if (!acceptedTerms) {
      errors['terms'] = 'You must accept the Terms and Privacy Policy.';
    }
    if (errors.isEmpty && await users.emailExists(mail)) {
      errors['email'] = 'This email is already registered.';
    }
    if (errors.isNotEmpty) return RegisterResult(errors);

    final id = await users.insert(
      email: mail,
      passwordHash: await hasher.hash(password),
      displayName: name,
    );

    // Meals and a profile saved before accounts existed belong to nobody
    // (user_id 0). The first person to register adopts them.
    if (await users.count() == 1) await database.claimLegacyData(id);

    return const RegisterResult({});
  }

  /// Wrong email and wrong password give the same message so the screen
  /// does not reveal which emails are registered.
  Future<LoginResult> login(String email, String password) async {
    final mail = normaliseEmail(email);
    if (mail.isEmpty || password.isEmpty) {
      return const LoginResult.failure('Please enter your email and password.');
    }

    final creds = await users.findByEmail(mail);
    // Hash work happens even for unknown emails so response time is similar.
    _dummyHash ??= await hasher.hash('not-a-real-password');
    final passwordOk =
        await hasher.verify(password, creds?.passwordHash ?? _dummyHash!);
    if (creds == null || !passwordOk) {
      return const LoginResult.failure(invalidCredentials);
    }

    if (creds.user.status == AccountStatus.suspended) {
      return const LoginResult.failure(
          'This account has been suspended. Please contact support.');
    }

    await users.touchLastLogin(creds.user.id);
    // Tell the database whose meals and profile to read and write.
    database.activeUserId = creds.user.id;
    session.start(creds.user);
    return LoginResult.success(creds.user);
  }

  void logout() {
    database.activeUserId = null;
    session.end();
  }
}
