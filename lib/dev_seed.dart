import 'data/user_repository.dart';
import 'models/account.dart';
import 'services/password_hasher.dart';

const demoPassword = 'Password123!';

/// DEVELOPMENT ONLY. Creates one account per role so each home screen can be
/// tried. main.dart only calls this in debug builds. Remove before the final
/// demo if you do not want known passwords in the database.
Future<void> seedDemoAccounts(
    UserRepository users, PasswordHasher hasher) async {
  if (await users.count() > 0) return;
  final hash = await hasher.hash(demoPassword); // one hash reused (dev only)

  await users.insert(
      email: 'normal@example.com', passwordHash: hash, displayName: 'Normal Demo');

  final premiumId = await users.insert(
      email: 'premium@example.com',
      passwordHash: hash,
      displayName: 'Premium Demo',
      role: UserRole.premium);
  await users.insertMembership(premiumId);

  await users.insert(
      email: 'admin@example.com',
      passwordHash: hash,
      displayName: 'Admin Demo',
      role: UserRole.admin);
}
