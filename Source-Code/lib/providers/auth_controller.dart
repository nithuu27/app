import 'package:flutter/foundation.dart';

import '../core/auth_exception.dart';
import '../models/auth_session.dart';
import '../models/auth_user.dart';
import '../services/auth_service.dart';

enum AuthStatus {
  initializing,
  onboarding,
  unauthenticated,
  unverified,
  authenticated,
}

class AuthController extends ChangeNotifier {
  AuthController({AuthService? authService})
      : _authService = authService ?? AuthService();

  final AuthService _authService;

  AuthStatus _status = AuthStatus.initializing;
  AuthSession? _session;
  bool _isBusy = false;
  bool _onboardingCompleted = false;
  String? _errorMessage;
  String? _infoMessage;
  String? _devVerificationCode;
  String? _devResetCode;
  String? _pendingResetEmail;

  AuthStatus get status => _status;
  AuthSession? get session => _session;
  AuthUser? get user => _session?.user;
  bool get isBusy => _isBusy;
  bool get onboardingCompleted => _onboardingCompleted;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;
  String? get devVerificationCode => _devVerificationCode;
  String? get devResetCode => _devResetCode;
  String? get pendingResetEmail => _pendingResetEmail;

  String get backendName => _authService.backendName;
  bool get isCloudBackend => _authService.isCloudBackend;
  bool get usesManualCodeVerification => _authService.usesManualCodeVerification;

  void clearMessages() {
    if (_errorMessage != null || _infoMessage != null) {
      _errorMessage = null;
      _infoMessage = null;
      notifyListeners();
    }
  }

  Future<void> initialize() async {
    _status = AuthStatus.initializing;
    notifyListeners();

    final state = await _authService.bootstrap();
    _onboardingCompleted = state.onboardingCompleted;
    _session = state.session;

    if (!_onboardingCompleted && _session == null) {
      _status = AuthStatus.onboarding;
    } else if (_session == null) {
      _status = AuthStatus.unauthenticated;
    } else if (!_session!.user.emailVerified) {
      _status = AuthStatus.unverified;
    } else {
      _status = AuthStatus.authenticated;
    }
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await _authService.completeOnboarding();
    _onboardingCompleted = true;
    _status = _session == null
        ? AuthStatus.unauthenticated
        : (_session!.user.emailVerified
            ? AuthStatus.authenticated
            : AuthStatus.unverified);
    notifyListeners();
  }

  Future<bool> register({
    required String displayName,
    String familyName = '',
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    _setBusy(true);
    try {
      final result = await _authService.register(
        displayName: displayName,
        familyName: familyName,
        email: email,
        password: password,
        rememberMe: rememberMe,
      );
      _session = result.session;
      _devVerificationCode = result.devVerificationCode;
      _onboardingCompleted = true;
      await _authService.completeOnboarding();
      _status = result.session.user.emailVerified
          ? AuthStatus.authenticated
          : AuthStatus.unverified;
      _infoMessage = result.devVerificationCode != null
          ? 'Account created! Enter the verification code below to activate your account.'
          : 'Account created! We sent a verification link to ${result.session.user.email}.';
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Something went wrong while creating your account.';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    _setBusy(true);
    try {
      final session = await _authService.login(
        email: email,
        password: password,
        rememberMe: rememberMe,
      );
      _session = session;
      _onboardingCompleted = true;
      await _authService.completeOnboarding();
      if (!session.user.emailVerified) {
        _status = AuthStatus.unverified;
        _infoMessage = 'Please verify your email address before continuing.';
        if (_authService.usesManualCodeVerification) {
          _devVerificationCode =
              await _authService.sendEmailVerification(session);
        }
      } else {
        _status = AuthStatus.authenticated;
        _infoMessage = null;
      }
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Unable to sign in right now. Please try again.';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> resendVerificationEmail() async {
    final current = _session;
    if (current == null) {
      _errorMessage = 'Sign in first to verify your email.';
      notifyListeners();
      return false;
    }
    _setBusy(true);
    try {
      final code = await _authService.sendEmailVerification(current);
      if (code != null) {
        _devVerificationCode = code;
        _infoMessage = 'A new verification code has been generated.';
      } else {
        _infoMessage = 'Verification email sent to ${current.user.email}.';
      }
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> verifyEmail({String? code}) async {
    final current = _session;
    if (current == null) {
      _errorMessage = 'Sign in first to verify your email.';
      notifyListeners();
      return false;
    }
    _setBusy(true);
    try {
      final updated = await _authService.verifyEmail(
        session: current,
        code: code,
      );
      _session = updated;
      _devVerificationCode = null;
      _status = AuthStatus.authenticated;
      _infoMessage = 'Email verified! Welcome to MealMatrx.';
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> requestPasswordReset(String email) async {
    _setBusy(true);
    try {
      final result = await _authService.requestPasswordReset(email: email);
      _pendingResetEmail = result.email;
      _devResetCode = result.devResetCode;
      _infoMessage = result.message;
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    _setBusy(true);
    try {
      await _authService.confirmPasswordReset(
        email: email,
        code: code,
        newPassword: newPassword,
      );
      _devResetCode = null;
      _pendingResetEmail = null;
      _infoMessage = 'Password updated! Sign in with your new password.';
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> logout() async {
    _setBusy(true);
    try {
      await _authService.logout(_session);
    } finally {
      _session = null;
      _devVerificationCode = null;
      _devResetCode = null;
      _pendingResetEmail = null;
      _status = AuthStatus.unauthenticated;
      _infoMessage = 'You have been signed out securely.';
      _setBusy(false);
    }
  }

  void _setBusy(bool value) {
    _isBusy = value;
    if (value) {
      _errorMessage = null;
    }
    notifyListeners();
  }
}
