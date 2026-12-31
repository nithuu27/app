import 'auth_user.dart';

class AuthSession {
  const AuthSession({
    required this.idToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.rememberMe,
    required this.user,
  });

  final String idToken;
  final String refreshToken;
  final DateTime expiresAt;
  final bool rememberMe;
  final AuthUser user;

  bool isExpired({DateTime? now}) {
    final current = (now ?? DateTime.now()).toUtc();
    return !expiresAt.toUtc().isAfter(current);
  }

  AuthSession copyWith({
    String? idToken,
    String? refreshToken,
    DateTime? expiresAt,
    bool? rememberMe,
    AuthUser? user,
  }) {
    return AuthSession(
      idToken: idToken ?? this.idToken,
      refreshToken: refreshToken ?? this.refreshToken,
      expiresAt: expiresAt ?? this.expiresAt,
      rememberMe: rememberMe ?? this.rememberMe,
      user: user ?? this.user,
    );
  }

  Map<String, dynamic> toJson() => {
        'idToken': idToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
        'rememberMe': rememberMe,
        'user': user.toJson(),
      };

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'];
    if (userMap is! Map<String, dynamic>) {
      throw const FormatException('Invalid session user payload.');
    }
    return AuthSession(
      idToken: json['idToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? '')?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      rememberMe: json['rememberMe'] as bool? ?? true,
      user: AuthUser.fromJson(userMap),
    );
  }
}
