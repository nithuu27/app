import '../core/app_config.dart';
import '../core/auth_exception.dart';
import '../models/auth_session.dart';
import '../models/auth_user.dart';
import 'auth_backend.dart';
import 'firebase_rest_auth_backend.dart';
import 'local_secure_auth_backend.dart';
import 'session_storage.dart';

class AuthBootstrapState {
  const AuthBootstrapState({
    required this.onboardingCompleted,
    this.session,
  });

  final bool onboardingCompleted;
  final AuthSession? session;
}

class AuthService {
  AuthService({
    AuthBackend? backend,
    SessionStorage? storage,
  })  : _backend = backend ?? _defaultBackend(),
        _storage = storage ?? SecureSessionStorage();

  final AuthBackend _backend;
  final SessionStorage _storage;

  static AuthBackend _defaultBackend() {
    if (AppConfig.hasFirebaseConfig) {
      return FirebaseRestAuthBackend(apiKey: AppConfig.firebaseApiKey);
    }
    return LocalSecureAuthBackend();
  }

  String get backendName => _backend.backendName;
  bool get isCloudBackend => _backend.isCloudBackend;
  bool get usesManualCodeVerification => _backend.usesManualCodeVerification;

  Future<AuthBootstrapState> bootstrap() async {
    final onboardingCompleted = await _storage.hasCompletedOnboarding();
    final savedSession = await _storage.readSession();
    if (savedSession == null) {
      return AuthBootstrapState(onboardingCompleted: onboardingCompleted);
    }

    if (!savedSession.rememberMe) {
      await _storage.clearSession();
      return AuthBootstrapState(onboardingCompleted: onboardingCompleted);
    }

    try {
      AuthSession active = savedSession;
      if (active.isExpired()) {
        active = await _backend.refreshSession(active);
      } else {
        final refreshedUser = await _backend.refreshUser(active);
        active = active.copyWith(user: refreshedUser);
      }
      await _storage.saveSession(active);
      return AuthBootstrapState(
        onboardingCompleted: onboardingCompleted,
        session: active,
      );
    } on AuthException catch (e) {
      if (e.code == AuthErrorCode.sessionExpired ||
          e.code == AuthErrorCode.userNotFound) {
        await _storage.clearSession();
        return AuthBootstrapState(onboardingCompleted: onboardingCompleted);
      }
      // If offline on a cloud backend, keep the saved non-expired session.
      if (!savedSession.isExpired()) {
        return AuthBootstrapState(
          onboardingCompleted: onboardingCompleted,
          session: savedSession,
        );
      }
      await _storage.clearSession();
      return AuthBootstrapState(onboardingCompleted: onboardingCompleted);
    }
  }

  Future<void> completeOnboarding() => _storage.setOnboardingCompleted(true);

  Future<RegistrationResult> register({
    required String displayName,
    String familyName = '',
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final result = await _backend.register(
      displayName: displayName,
      familyName: familyName,
      email: email,
      password: password,
      rememberMe: rememberMe,
    );
    await _storage.saveSession(result.session);
    return result;
  }

  Future<AuthSession> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final session = await _backend.login(
      email: email,
      password: password,
      rememberMe: rememberMe,
    );
    if (rememberMe) {
      await _storage.saveSession(session);
    } else {
      await _storage.clearSession();
    }
    return session;
  }

  Future<String?> sendEmailVerification(AuthSession session) {
    return _backend.sendEmailVerification(session);
  }

  Future<AuthSession> verifyEmail({
    required AuthSession session,
    String? code,
  }) async {
    final updated = await _backend.verifyEmail(session: session, code: code);
    if (updated.rememberMe) {
      await _storage.saveSession(updated);
    }
    return updated;
  }

  Future<AuthUser> refreshUser(AuthSession session) async {
    final user = await _backend.refreshUser(session);
    final updated = session.copyWith(user: user);
    if (updated.rememberMe) {
      await _storage.saveSession(updated);
    }
    return user;
  }

  Future<PasswordResetRequestResult> requestPasswordReset({
    required String email,
  }) {
    return _backend.requestPasswordReset(email: email);
  }

  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) {
    return _backend.confirmPasswordReset(
      email: email,
      code: code,
      newPassword: newPassword,
    );
  }

  Future<void> logout(AuthSession? session) async {
    try {
      await _backend.logout(session);
    } finally {
      await _storage.clearSession();
    }
  }
}
