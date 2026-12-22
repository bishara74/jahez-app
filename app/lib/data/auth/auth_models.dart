/// Who is signed in, as the server describes them.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    this.email,
    required this.role,
    required this.demo,
    required this.google,
    required this.hasPassword,
  });

  final String id;
  final String name;
  final String? email;
  final UserRole role;
  final bool demo;
  final bool google;
  final bool hasPassword;

  bool get isStaff => role == UserRole.staff || isManager;

  /// Sees the sales dashboard, on top of everything staff can do.
  bool get isManager => role == UserRole.manager || role == UserRole.admin;
  bool get isDriver => role == UserRole.driver;

  String get initial => name.trim().isEmpty ? '?' : String.fromCharCode(name.trim().runes.first).toUpperCase();

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: j['id'] as String,
    name: j['name'] as String,
    email: j['email'] as String?,
    role: UserRole.parse(j['role'] as String?),
    demo: j['demo'] as bool? ?? false,
    google: j['google'] as bool? ?? false,
    hasPassword: j['hasPassword'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role.wire,
    'demo': demo,
    'google': google,
    'hasPassword': hasPassword,
  };
}

enum UserRole {
  customer('CUSTOMER'),
  driver('DRIVER'),
  staff('STAFF'),
  manager('MANAGER'),
  admin('ADMIN');

  const UserRole(this.wire);
  final String wire;

  static UserRole parse(String? s) => values.firstWhere((r) => r.wire == s, orElse: () => customer);
}

/// What the server returns after any successful sign-in.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.expiresIn,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final int expiresIn;
  final String refreshToken;
  final AppUser user;

  factory AuthTokens.fromJson(Map<String, dynamic> j) => AuthTokens(
    accessToken: j['accessToken'] as String,
    expiresIn: (j['expiresIn'] as num).toInt(),
    refreshToken: j['refreshToken'] as String,
    user: AppUser.fromJson(j['user'] as Map<String, dynamic>),
  );
}

/// Sign-in options the server has switched on.
class AuthConfig {
  const AuthConfig({this.googleClientId, this.resetEmails = false});
  final String? googleClientId;
  final bool resetEmails;

  factory AuthConfig.fromJson(Map<String, dynamic> j) =>
      AuthConfig(googleClientId: j['googleClientId'] as String?, resetEmails: j['resetEmails'] as bool? ?? false);
}
