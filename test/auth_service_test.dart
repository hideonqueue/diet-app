import 'package:diet_app/data/app_database.dart';
import 'package:diet_app/data/user_repository.dart';
import 'package:diet_app/models/account.dart';
import 'package:diet_app/services/auth_service.dart';
import 'package:diet_app/services/password_hasher.dart';
import 'package:diet_app/services/session_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase appDb;
  late UserRepository users;
  late SessionManager session;
  late AuthService auth;

  setUp(() {
    appDb = AppDatabase.forTesting(inMemoryDatabasePath);
    users = UserRepository(appDb);
    session = SessionManager();
    // Few rounds only to keep the tests fast.
    auth = AuthService(users, const PasswordHasher(iterations: 1000), session, appDb);
  });

  tearDown(() => appDb.close());

  Future<RegisterResult> registerValid({String email = 'Yujin@Example.com'}) =>
      auth.register(
        displayName: 'Yujin',
        email: email,
        password: 'Passw0rdX',
        confirmPassword: 'Passw0rdX',
        acceptedTerms: true,
      );

  group('register', () {
    test('creates a Normal User and never stores the plain password', () async {
      expect((await registerValid()).ok, true);
      final db = await appDb.database;
      final row = (await db.query('user_account')).single;
      expect(row['role'], 'normal');
      expect(row['email'], 'yujin@example.com');
      final hash = row['password_hash'] as String;
      expect(hash.startsWith('pbkdf2-sha256:'), true);
      expect(hash.contains('Passw0rdX'), false);
    });

    test('rejects a duplicate email (case-insensitive)', () async {
      await registerValid();
      final r = await registerValid(email: 'YUJIN@example.com');
      expect(r.errors['email'], isNotNull);
    });

    test('field validation', () async {
      final r = await auth.register(
        displayName: ' ',
        email: 'not-an-email',
        password: 'short',
        confirmPassword: 'different',
        acceptedTerms: false,
      );
      expect(r.errors.keys.toSet(),
          {'displayName', 'email', 'password', 'confirmPassword', 'terms'});
    });
  });

  group('login / logout', () {
    test('success starts a session and points the database at that user',
        () async {
      await registerValid();
      final r = await auth.login('yujin@example.com', 'Passw0rdX');
      expect(r.ok, true);
      expect(session.isLoggedIn, true);
      expect(session.currentUser!.role, UserRole.normal);
      expect(appDb.activeUserId, session.currentUser!.id);
    });

    test('logout ends the session and clears the active user', () async {
      await registerValid();
      await auth.login('yujin@example.com', 'Passw0rdX');
      auth.logout();
      expect(session.isLoggedIn, false);
      expect(appDb.activeUserId, isNull);
    });

    test('wrong password and unknown email give the same message', () async {
      await registerValid();
      final wrong = await auth.login('yujin@example.com', 'WrongPass1');
      final unknown = await auth.login('nobody@example.com', 'Passw0rdX');
      expect(wrong.error, AuthService.invalidCredentials);
      expect(unknown.error, AuthService.invalidCredentials);
      expect(session.isLoggedIn, false);
    });

    test('suspended accounts cannot log in', () async {
      await registerValid();
      final db = await appDb.database;
      await db.update('user_account', {'account_status': 'suspended'});
      final r = await auth.login('yujin@example.com', 'Passw0rdX');
      expect(r.ok, false);
      expect(session.isLoggedIn, false);
    });
  });

  group('roles', () {
    test('premium access needs the role AND an active membership', () async {
      final id = await users.insert(
          email: 'p@example.com',
          passwordHash: 'x',
          displayName: 'P',
          role: UserRole.premium);
      var u = (await users.findByEmail('p@example.com'))!.user;
      expect(u.hasPremiumAccess, false);

      await users.insertMembership(id);
      u = (await users.findByEmail('p@example.com'))!.user;
      expect(u.hasPremiumAccess, true);
    });

    test('an expired membership does not grant premium', () async {
      final id = await users.insert(
          email: 'e@example.com',
          passwordHash: 'x',
          displayName: 'E',
          role: UserRole.premium);
      await users.insertMembership(id,
          endDate: DateTime.now().subtract(const Duration(days: 1)));
      final u = (await users.findByEmail('e@example.com'))!.user;
      expect(u.hasPremiumAccess, false);
    });

    test('a Normal User is not premium and not admin', () async {
      await registerValid();
      final u = (await users.findByEmail('yujin@example.com'))!.user;
      expect(u.hasPremiumAccess, false);
      expect(u.isAdmin, false);
    });
  });

  test('PasswordHasher accepts the right password, rejects wrong or garbage',
      () async {
    const h = PasswordHasher(iterations: 1000);
    final stored = await h.hash('Secret123');
    expect(await h.verify('Secret123', stored), true);
    expect(await h.verify('secret123', stored), false);
    expect(await h.verify('Secret123', 'garbage'), false);
    expect(stored, isNot(await h.hash('Secret123'))); // fresh salt each time
  });
}
