import 'package:sqflite/sqflite.dart';

import '../models/account.dart';
import 'app_database.dart';

class UserCredentials {
  final UserAccount user;
  final String passwordHash;
  const UserCredentials(this.user, this.passwordHash);
}

/// Reads and writes user_account and premium_membership.
class UserRepository {
  UserRepository(this._appDb);
  final AppDatabase _appDb;

  Future<Database> get _db => _appDb.database;

  /// [email] must already be trimmed and lower-cased by the caller.
  Future<int> insert({
    required String email,
    required String passwordHash,
    required String displayName,
    UserRole role = UserRole.normal,
  }) async =>
      (await _db).insert('user_account', {
        'email': email,
        'password_hash': passwordHash,
        'display_name': displayName,
        'role': role.name,
        'account_status': AccountStatus.active.name,
        'registered_at': DateTime.now().toIso8601String(),
      });

  Future<bool> emailExists(String email) async {
    final rows = await (await _db).query('user_account',
        columns: ['user_id'], where: 'email = ?', whereArgs: [email], limit: 1);
    return rows.isNotEmpty;
  }

  Future<UserCredentials?> findByEmail(String email) async {
    final rows = await (await _db)
        .query('user_account', where: 'email = ?', whereArgs: [email], limit: 1);
    if (rows.isEmpty) return null;
    final m = rows.first;
    final premium = await hasActiveMembership(m['user_id'] as int);
    return UserCredentials(
      UserAccount.fromMap(m, hasActiveMembership: premium),
      m['password_hash'] as String,
    );
  }

  Future<void> touchLastLogin(int userId) async {
    await (await _db).update(
      'user_account',
      {'last_login_at': DateTime.now().toIso8601String()},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  Future<bool> hasActiveMembership(int userId) async {
    final rows = await (await _db).query(
      'premium_membership',
      columns: ['membership_id'],
      where: 'user_id = ? AND is_active = 1 AND (end_date IS NULL OR end_date > ?)',
      whereArgs: [userId, DateTime.now().toIso8601String()],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> insertMembership(int userId, {DateTime? endDate}) async =>
      (await _db).insert('premium_membership', {
        'user_id': userId,
        'start_date': DateTime.now().toIso8601String(),
        'end_date': endDate?.toIso8601String(),
        'is_active': 1,
      });

  Future<int> count() async =>
      Sqflite.firstIntValue(await (await _db)
          .rawQuery('SELECT COUNT(*) FROM user_account')) ??
      0;
}
