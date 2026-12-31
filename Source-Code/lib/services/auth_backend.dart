import '../models/auth_session.dart';
import '../models/auth_user.dart';

class PasswordResetRequestResult {
  const PasswordResetRequestResult({
    required this.email,
    required this.message,
    this.devResetCode,
  });

  final String email;
  final String message;

  /// Populated only by the local development backend so testers can complete
  /// the reset flow without an SMTP email server.
  final String? devResetCode;
}

class RegistrationResult {
  const RegistrationResult({
    required this.session,
    this.devVerificationCode,
  });

  final AuthSession session;

  /// Populated only by the local development backend so testers can verify
  /// email without an SMTP email server.
  final String? devVerificationCode;
}

abstract class AuthBackend {
  String get backendName;
  bool get isCloudBackend;
  bool get usesManualCodeVerification;

  Future<RegistrationResult> register({
    required String displayName,
    String familyName = '',
    required String email,
    required String password,
    bool rememberMe = true,
  });

  Future<AuthSession> login({
    required String email,
    required String password,
    bool rememberMe = true,
  });

  Future<AuthSession> refreshSession(AuthSession session);

  Future<AuthUser> refreshUser(AuthSession session);

  /// Sends a verification email or regenerates a 6-digit verification code.
  /// Returns the dev code when running against the local backend.
  Future<String?> sendEmailVerification(AuthSession session);

  Future<AuthSession> verifyEmail({
    required AuthSession session,
    String? code,
  });

  Future<PasswordResetRequestResult> requestPasswordReset({
    required String email,
  });

  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  });

  Future<void> logout(AuthSession? session);
}
