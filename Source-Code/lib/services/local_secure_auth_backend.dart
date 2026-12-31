import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_config.dart';
import '../core/auth_exception.dart';
import '../models/auth_session.dart';
import '../models/auth_user.dart';
import '../utils/password_hasher.dart';
import '../utils/validators.dart';
import 'auth_backend.dart';

/// Persistent local authentication backend using per-user random salts and
/// iterated HMAC-SHA256 password hashing. Enforces unique emails, supports
/// expiring single-use verification & reset codes, and issues random tokens.
///
/// Automatically used when `FIREBASE_API_KEY` is not supplied so every flow
/// works offline, in demos, and in automated tests.
class LocalSecureAuthBackend implements AuthBackend {
  LocalSecureAuthBackend({
    this._preferences,
    this._hashIterations = PasswordHasher.defaultIterations,
    DateTime Function()? clock,
    this._useMemoryStore = false,
  }) : _clock = clock ?? DateTime.now;

  static const String _accountsKey = 'mealmatrx.auth.local.accounts.v1';

  final int _hashIterations;
  final DateTime Function() _clock;
  final bool _useMemoryStore;
  SharedPreferences? _preferences;
  final Map<String, Map<String, dynamic>> _memoryAccounts = {};

  @override
  String get backendName => 'Local Secure Store';

  @override
  bool get isCloudBackend => false;

  @override
  bool get usesManualCodeVerification => true;

  DateTime _nowUtc() => _clock().toUtc();

  Future<Map<String, Map<String, dynamic>>> _loadAccounts() async {
    if (_useMemoryStore) {
      return _memoryAccounts.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value)),
      );
    }
    final prefs = _preferences ??= await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) {
      return {};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return {};
      }
      return decoded.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value as Map)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAccounts(Map<String, Map<String, dynamic>> accounts) async {
    if (_useMemoryStore) {
      _memoryAccounts
        ..clear()
        ..addAll(accounts);
      return;
    }
    final prefs = _preferences ??= await SharedPreferences.getInstance();
    await prefs.setString(_accountsKey, jsonEncode(accounts));
  }

  AuthUser _userFromRecord(Map<String, dynamic> record) {
    return AuthUser(
      uid: record['uid'] as String,
      email: record['email'] as String,
      displayName: record['displayName'] as String,
      familyName: record['familyName'] as String? ?? '',
      emailVerified: record['emailVerified'] as bool? ?? false,
      createdAt: DateTime.parse(record['createdAt'] as String).toUtc(),
    );
  }

  AuthSession _issueSession(
    Map<String, dynamic> record, {
    required bool rememberMe,
  }) {
    final now = _nowUtc();
    final idToken = PasswordHasher.generateToken();
    final refreshToken = PasswordHasher.generateToken();
    final expiresAt = now.add(AppConfig.sessionLifetime);

    record['activeRefreshToken'] = refreshToken;
    record['activeIdToken'] = idToken;
    record['sessionExpiresAt'] = expiresAt.toIso8601String();

    return AuthSession(
      idToken: idToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
      rememberMe: rememberMe,
      user: _userFromRecord(record),
    );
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
    if (Validators.email(normalizedEmail) != null) {
      throw const AuthException(
        AuthErrorCode.invalidEmail,
        'Enter a valid email address.',
      );
    }
    final passwordError = Validators.strongPassword(password);
    if (passwordError != null) {
      throw AuthException(AuthErrorCode.weakPassword, passwordError);
    }

    final accounts = await _loadAccounts();
    if (accounts.containsKey(normalizedEmail)) {
      throw const AuthException(
        AuthErrorCode.emailAlreadyExists,
        'An account with this email already exists. Please sign in instead.',
      );
    }

    final now = _nowUtc();
    final salt = PasswordHasher.generateSalt();
    final passwordHash = PasswordHasher.hashPassword(
      password: password,
      salt: salt,
      iterations: _hashIterations,
    );
    final verificationCode = PasswordHasher.generateNumericCode();
    final record = <String, dynamic>{
      'uid': 'usr_${PasswordHasher.generateToken(length: 12)}',
      'email': normalizedEmail,
      'displayName': displayName.trim(),
      'familyName': familyName.trim(),
      'passwordSalt': salt,
      'passwordHash': passwordHash,
      'hashIterations': _hashIterations,
      'emailVerified': false,
      'verificationCode': verificationCode,
      'verificationExpiresAt':
          now.add(AppConfig.verificationCodeTtl).toIso8601String(),
      'resetCode': null,
      'resetExpiresAt': null,
      'createdAt': now.toIso8601String(),
    };

    final session = _issueSession(record, rememberMe: rememberMe);
    accounts[normalizedEmail] = record;
    await _saveAccounts(accounts);

    return RegistrationResult(
      session: session,
      devVerificationCode: verificationCode,
    );
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final normalizedEmail = Validators.normalizeEmail(email);
    if (Validators.email(normalizedEmail) != null) {
      throw const AuthException(
        AuthErrorCode.invalidEmail,
        'Enter a valid email address.',
      );
    }

    final accounts = await _loadAccounts();
    final record = accounts[normalizedEmail];
    if (record == null) {
      throw const AuthException(
        AuthErrorCode.invalidCredentials,
        'Invalid email or password. Please check your details and try again.',
      );
    }

    final salt = record['passwordSalt'] as String;
    final expectedHash = record['passwordHash'] as String;
    final iterations = record['hashIterations'] as int? ?? _hashIterations;
    final valid = PasswordHasher.verifyPassword(
      password: password,
      salt: salt,
      expectedHash: expectedHash,
      iterations: iterations,
    );
    if (!valid) {
      throw const AuthException(
        AuthErrorCode.invalidCredentials,
        'Invalid email or password. Please check your details and try again.',
      );
    }

    final session = _issueSession(record, rememberMe: rememberMe);
    accounts[normalizedEmail] = record;
    await _saveAccounts(accounts);
    return session;
  }

  @override
  Future<AuthSession> refreshSession(AuthSession session) async {
    final accounts = await _loadAccounts();
    final record = accounts[Validators.normalizeEmail(session.user.email)];
    if (record == null) {
      throw const AuthException(
        AuthErrorCode.sessionExpired,
        'Your session is no longer valid. Please sign in again.',
      );
    }

    final storedRefresh = record['activeRefreshToken'] as String?;
    if (storedRefresh == null ||
        !PasswordHasher.constantTimeEquals(storedRefresh, session.refreshToken)) {
      throw const AuthException(
        AuthErrorCode.sessionExpired,
        'Your session has expired. Please sign in again.',
      );
    }

    final refreshed = _issueSession(record, rememberMe: session.rememberMe);
    accounts[Validators.normalizeEmail(session.user.email)] = record;
    await _saveAccounts(accounts);
    return refreshed;
  }

  @override
  Future<AuthUser> refreshUser(AuthSession session) async {
    final accounts = await _loadAccounts();
    final record = accounts[Validators.normalizeEmail(session.user.email)];
    if (record == null) {
      throw const AuthException(
        AuthErrorCode.sessionExpired,
        'Your account could not be found. Please sign in again.',
      );
    }
    return _userFromRecord(record);
  }

  @override
  Future<String?> sendEmailVerification(AuthSession session) async {
    final accounts = await _loadAccounts();
    final key = Validators.normalizeEmail(session.user.email);
    final record = accounts[key];
    if (record == null) {
      throw const AuthException(
        AuthErrorCode.userNotFound,
        'Account not found. Please register again.',
      );
    }
    final code = PasswordHasher.generateNumericCode();
    record['verificationCode'] = code;
    record['verificationExpiresAt'] =
        _nowUtc().add(AppConfig.verificationCodeTtl).toIso8601String();
    accounts[key] = record;
    await _saveAccounts(accounts);
    return code;
  }

  @override
  Future<AuthSession> verifyEmail({
    required AuthSession session,
    String? code,
  }) async {
    final accounts = await _loadAccounts();
    final key = Validators.normalizeEmail(session.user.email);
    final record = accounts[key];
    if (record == null) {
      throw const AuthException(
        AuthErrorCode.userNotFound,
        'Account not found. Please sign in again.',
      );
    }

    if (record['emailVerified'] == true) {
      return session.copyWith(user: _userFromRecord(record));
    }

    final expectedCode = record['verificationCode'] as String?;
    final expiryRaw = record['verificationExpiresAt'] as String?;
    final inputCode = (code ?? '').trim();

    if (inputCode.isEmpty || expectedCode == null || expectedCode.isEmpty) {
      throw const AuthException(
        AuthErrorCode.invalidCode,
        'Enter the 6-digit verification code.',
      );
    }

    final expiry = expiryRaw != null ? DateTime.tryParse(expiryRaw)?.toUtc() : null;
    if (expiry == null || !_nowUtc().isBefore(expiry)) {
      throw const AuthException(
        AuthErrorCode.codeExpired,
        'This verification code has expired. Request a new code.',
      );
    }

    if (!PasswordHasher.constantTimeEquals(inputCode, expectedCode)) {
      throw const AuthException(
        AuthErrorCode.invalidCode,
        'Incorrect verification code. Please try again.',
      );
    }

    record['emailVerified'] = true;
    record['verificationCode'] = null;
    record['verificationExpiresAt'] = null;
    accounts[key] = record;
    await _saveAccounts(accounts);

    return session.copyWith(user: _userFromRecord(record));
  }

  @override
  Future<PasswordResetRequestResult> requestPasswordReset({
    required String email,
  }) async {
    final normalizedEmail = Validators.normalizeEmail(email);
    if (Validators.email(normalizedEmail) != null) {
      throw const AuthException(
        AuthErrorCode.invalidEmail,
        'Enter a valid email address.',
      );
    }

    final accounts = await _loadAccounts();
    final record = accounts[normalizedEmail];
    if (record == null) {
      throw const AuthException(
        AuthErrorCode.userNotFound,
        'No account was found for this email address.',
      );
    }

    final resetCode = PasswordHasher.generateNumericCode();
    record['resetCode'] = resetCode;
    record['resetExpiresAt'] =
        _nowUtc().add(AppConfig.resetCodeTtl).toIso8601String();
    accounts[normalizedEmail] = record;
    await _saveAccounts(accounts);

    return PasswordResetRequestResult(
      email: normalizedEmail,
      message: 'A 6-digit password reset code has been generated for $normalizedEmail.',
      devResetCode: resetCode,
    );
  }

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final normalizedEmail = Validators.normalizeEmail(email);
    final passwordError = Validators.strongPassword(newPassword);
    if (passwordError != null) {
      throw AuthException(AuthErrorCode.weakPassword, passwordError);
    }

    final accounts = await _loadAccounts();
    final record = accounts[normalizedEmail];
    if (record == null) {
      throw const AuthException(
        AuthErrorCode.userNotFound,
        'No account was found for this email address.',
      );
    }

    final expectedCode = record['resetCode'] as String?;
    final expiryRaw = record['resetExpiresAt'] as String?;
    final trimmedCode = code.trim();

    if (expectedCode == null || expectedCode.isEmpty) {
      throw const AuthException(
        AuthErrorCode.invalidCode,
        'No active reset code found. Request a new reset code.',
      );
    }

    final expiry = expiryRaw != null ? DateTime.tryParse(expiryRaw)?.toUtc() : null;
    if (expiry == null || !_nowUtc().isBefore(expiry)) {
      throw const AuthException(
        AuthErrorCode.codeExpired,
        'This reset code has expired. Request a new reset code.',
      );
    }

    if (!PasswordHasher.constantTimeEquals(trimmedCode, expectedCode)) {
      throw const AuthException(
        AuthErrorCode.invalidCode,
        'Incorrect reset code. Please check and try again.',
      );
    }

    final newSalt = PasswordHasher.generateSalt();
    record['passwordSalt'] = newSalt;
    record['passwordHash'] = PasswordHasher.hashPassword(
      password: newPassword,
      salt: newSalt,
      iterations: _hashIterations,
    );
    record['hashIterations'] = _hashIterations;
    record['resetCode'] = null;
    record['resetExpiresAt'] = null;
    // Invalidate existing sessions after password change.
    record['activeRefreshToken'] = null;
    record['activeIdToken'] = null;
    record['sessionExpiresAt'] = null;

    accounts[normalizedEmail] = record;
    await _saveAccounts(accounts);
  }

  @override
  Future<void> logout(AuthSession? session) async {
    if (session == null) return;
    final accounts = await _loadAccounts();
    final key = Validators.normalizeEmail(session.user.email);
    final record = accounts[key];
    if (record == null) return;
    record['activeRefreshToken'] = null;
    record['activeIdToken'] = null;
    record['sessionExpiresAt'] = null;
    accounts[key] = record;
    await _saveAccounts(accounts);
  }
}
