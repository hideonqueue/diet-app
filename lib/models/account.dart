// Login accounts (US01, US02, US20). Not the same thing as UserProfile:
// the account says WHO you are and what you may do, the profile holds your
// body measurements and goals.

enum UserRole { normal, premium, admin }

extension UserRoleLabel on UserRole {
  String get label => switch (this) {
        UserRole.normal => 'Normal User',
        UserRole.premium => 'Premium User',
        UserRole.admin => 'Admin',
      };
}

enum AccountStatus { active, suspended }

/// A signed-in or stored user. Never holds the password or its hash.
class UserAccount {
  final int id;
  final String email;
  final String displayName;
  final UserRole role;
  final AccountStatus status;
  final DateTime registeredAt;
  final DateTime? lastLoginAt;

  /// True when an active, unexpired row exists in premium_membership.
  final bool hasActiveMembership;

  const UserAccount({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.status,
    required this.registeredAt,
    this.lastLoginAt,
    this.hasActiveMembership = false,
  });

  bool get isAdmin => role == UserRole.admin;

  /// Premium features need the Premium role AND a live membership.
  bool get hasPremiumAccess =>
      role == UserRole.premium && hasActiveMembership;

  factory UserAccount.fromMap(Map<String, Object?> m,
          {bool hasActiveMembership = false}) =>
      UserAccount(
        id: m['user_id'] as int,
        email: m['email'] as String,
        displayName: m['display_name'] as String,
        role: UserRole.values.byName(m['role'] as String),
        status: AccountStatus.values.byName(m['account_status'] as String),
        registeredAt: DateTime.parse(m['registered_at'] as String),
        lastLoginAt: m['last_login_at'] == null
            ? null
            : DateTime.parse(m['last_login_at'] as String),
        hasActiveMembership: hasActiveMembership,
      );
}
