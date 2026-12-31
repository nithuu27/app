import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/auth_exception.dart';
import '../models/auth_session.dart';
import '../models/auth_user.dart';
import '../utils/validators.dart';
import 'auth_backend.dart';

/// Real Firebase Authentication REST backend (Identity Toolkit + Secure Token API).
///
/// Activated automatically when `--dart-define=FIREBASE_API_KEY=<web_api_key>` is provided.
class FirebaseRestAuthBackend implements AuthBackend {
  FirebaseRestAuthBackend({
    required this.apiKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  static const String _identityBase = 'https://identitytoolkit.googleapis.com/v1';
  static const String _secureTokenBase = 'https://securetoken.googleapis.com/v1';

  final String apiKey;
  final http.Client _client;

  @override
  String get backendName => 'Firebase Auth';

  @override
  bool get isCloudBackend => true;

  @override
  bool get usesManualCodeVerification => false;

  Uri _identityUri(String action) =>
      Uri.parse('$_identityBase/accounts:$action?key=$apiKey');

  Uri _tokenUri() => Uri.parse('$_secureTokenBase/token?key=$apiKey');

  Future<Map<String, dynamic>> _postJson(
    Uri uri,
    Map<String, dynamic> body, {
    bool isFormEncoded = false,
  }) async {
    try {
      final response = await _client.post(
        uri,
        headers: {
          'Content-Type': isFormEncoded
              ? 'application/x-www-form-urlencoded'
              : 'application/json',
        },
        body: isFormEncoded ? body : jsonEncode(body),
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 400) {
        final error = data['error'];
        final message = error is Map<String, dynamic>
            ? (error['message'] as String? ?? 'UNKNOWN_ERROR')
            : 'UNKNOWN_ERROR';
        throw _mapFirebaseError(message);
      }
      return data;
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        AuthErrorCode.networkError,
        'Unable to reach the authentication server. Check your internet connection.',
      );
    }
  }

  AuthException _mapFirebaseError(String code) {
    final normalized = code.split(' ').first.trim();
    switch (normalized) {
      case 'EMAIL_EXISTS':
        return const AuthException(
          AuthErrorCode.emailAlreadyExists,
          'An account with this email already exists. Please sign in instead.',
        );
      case 'INVALID_EMAIL':
        return const AuthException(
          AuthErrorCode.invalidEmail,
          'Enter a valid email address.',
        );
      case 'EMAIL_NOT_FOUND':
      case 'INVALID_PASSWORD':
      case 'INVALID_LOGIN_CREDENTIALS':
        return const AuthException(
          AuthErrorCode.invalidCredentials,
          'Invalid email or password. Please check your details and try again.',
        );
      case 'WEAK_PASSWORD':
        return const AuthException(
          AuthErrorCode.weakPassword,
          'Password is too weak. Choose a stronger password.',
        );
      case 'INVALID_OOB_CODE':
        return const AuthException(
          AuthErrorCode.invalidCode,
          'The verification or reset code is invalid.',
        );
      case 'EXPIRED_OOB_CODE':
        return const AuthException(
          AuthErrorCode.codeExpired,
          'This code has expired. Request a new one.',
        );
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return const AuthException(
          AuthErrorCode.tooManyRequests,
          'Too many attempts. Please wait a moment and try again.',
        );
      case 'TOKEN_EXPIRED':
      case 'INVALID_REFRESH_TOKEN':
      case 'INVALID_ID_TOKEN':
        return const AuthException(
          AuthErrorCode.sessionExpired,
          'Your session has expired. Please sign in again.',
        );
      default:
        return AuthException(
          AuthErrorCode.backendError,
          'Authentication failed ($normalized). Please try again.',
        );
    }
  }

  AuthUser _parseUser(Map<String, dynamic> data, {String fallbackFamily = ''}) {
    final createdMillis = int.tryParse(data['createdAt'] as String? ?? '');
    return AuthUser(
      uid: data['localId'] as String? ?? '',
      email: Validators.normalizeEmail(data['email'] as String? ?? ''),
      displayName: data['displayName'] as String? ?? '',
      familyName: fallbackFamily,
      emailVerified: data['emailVerified'] as bool? ?? false,
      createdAt: createdMillis != null
          ? DateTime.fromMillisecondsSinceEpoch(createdMillis, isUtc: true)
          : DateTime.now().toUtc(),
    );
  }

  DateTime _expiryFromSeconds(Object? raw) {
    final seconds = int.tryParse(raw?.toString() ?? '') ?? 3600;
    return DateTime.now().toUtc().add(Duration(seconds: seconds));
  }

  @override
  Future<RegistrationResult> register({
    required String displayName,
    String familyName = '',
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final normalizedEmail = Validators.normalizeEmail(email);
    final signUpData = await _postJson(
      _identityUri('signUp'),
      {
        'email': normalizedEmail,
        'password': password,
        'returnSecureToken': true,
      },
    );

    final idToken = signUpData['idToken'] as String;
    final refreshToken = signUpData['refreshToken'] as String;
    final expiresAt = _expiryFromSeconds(signUpData['expiresIn']);

    // Persist display name on the Firebase user profile.
    await _postJson(
      _identityUri('update'),
      {
        'idToken': idToken,
        'displayName': displayName.trim(),
        'returnSecureToken': false,
      },
    );

    // Send real Firebase verification email.
    await _postJson(
      _identityUri('sendOobCode'),
      {
        'requestType': 'VERIFY_EMAIL',
        'idToken': idToken,
      },
    );

    final user = AuthUser(
      uid: signUpData['localId'] as String? ?? '',
      email: normalizedEmail,
      displayName: displayName.trim(),
      familyName: familyName.trim(),
      emailVerified: false,
      createdAt: DateTime.now().toUtc(),
    );

    return RegistrationResult(
      session: AuthSession(
        idToken: idToken,
        refreshToken: refreshToken,
        expiresAt: expiresAt,
        rememberMe: rememberMe,
        user: user,
      ),
    );
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final data = await _postJson(
      _identityUri('signInWithPassword'),
      {
        'email': Validators.normalizeEmail(email),
        'password': password,
        'returnSecureToken': true,
      },
    );

    final idToken = data['idToken'] as String;
    final refreshToken = data['refreshToken'] as String;
    final expiresAt = _expiryFromSeconds(data['expiresIn']);

    final lookup = await _postJson(_identityUri('lookup'), {'idToken': idToken});
    final users = lookup['users'] as List<dynamic>? ?? const [];
    final userData = users.isNotEmpty
        ? users.first as Map<String, dynamic>
        : data;

    return AuthSession(
      idToken: idToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
      rememberMe: rememberMe,
      user: _parseUser(userData),
    );
  }

  @override
  Future<AuthSession> refreshSession(AuthSession session) async {
    final data = await _postJson(
      _tokenUri(),
      {
        'grant_type': 'refresh_token',
        'refresh_token': session.refreshToken,
      },
      isFormEncoded: true,
    );

    final newIdToken = data['id_token'] as String;
    final newRefreshToken = data['refresh_token'] as String;
    final expiresAt = _expiryFromSeconds(data['expires_in']);

    final refreshed = session.copyWith(
      idToken: newIdToken,
      refreshToken: newRefreshToken,
      expiresAt: expiresAt,
    );
    final user = await refreshUser(refreshed);
    return refreshed.copyWith(user: user);
  }

  @override
  Future<AuthUser> refreshUser(AuthSession session) async {
    final lookup = await _postJson(
      _identityUri('lookup'),
      {'idToken': session.idToken},
    );
    final users = lookup['users'] as List<dynamic>? ?? const [];
    if (users.isEmpty) {
      throw const AuthException(
        AuthErrorCode.sessionExpired,
        'Your session is no longer valid. Please sign in again.',
      );
    }
    return _parseUser(
      users.first as Map<String, dynamic>,
      fallbackFamily: session.user.familyName,
    );
  }

  @override
  Future<String?> sendEmailVerification(AuthSession session) async {
    await _postJson(
      _identityUri('sendOobCode'),
      {
        'requestType': 'VERIFY_EMAIL',
        'idToken': session.idToken,
      },
    );
    return null;
  }

  @override
  Future<AuthSession> verifyEmail({
    required AuthSession session,
    String? code,
  }) async {
    if (code != null && code.trim().isNotEmpty) {
      await _postJson(
        _identityUri('update'),
        {'oobCode': code.trim()},
      );
    }
    final user = await refreshUser(session);
    if (!user.emailVerified) {
      throw const AuthException(
        AuthErrorCode.emailNotVerified,
        'Your email is not verified yet. Open the link sent to your inbox, then tap check again.',
      );
    }
    return session.copyWith(user: user);
  }

  @override
  Future<PasswordResetRequestResult> requestPasswordReset({
    required String email,
  }) async {
    final normalizedEmail = Validators.normalizeEmail(email);
    await _postJson(
      _identityUri('sendOobCode'),
      {
        'requestType': 'PASSWORD_RESET',
        'email': normalizedEmail,
      },
    );
    return PasswordResetRequestResult(
      email: normalizedEmail,
      message: 'Password reset instructions have been sent to $normalizedEmail.',
    );
  }

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _postJson(
      _identityUri('resetPassword'),
      {
        'oobCode': code.trim(),
        'newPassword': newPassword,
      },
    );
  }

  @override
  Future<void> logout(AuthSession? session) async {
    // Firebase ID tokens are stateless JWTs; clearing the locally stored
    // encrypted session and refresh token signs the user out cleanly.
  }
}
