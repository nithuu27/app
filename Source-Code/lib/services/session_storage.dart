import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_session.dart';

abstract class SessionStorage {
  Future<void> saveSession(AuthSession session);
  Future<AuthSession?> readSession();
  Future<void> clearSession();

  Future<bool> hasCompletedOnboarding();
  Future<void> setOnboardingCompleted(bool value);
}

/// Production session storage backed by platform secure storage (Android Keystore,
/// iOS Keychain, Web Crypto / encrypted browser storage) with non-sensitive
/// onboarding flag stored in SharedPreferences.
class SecureSessionStorage implements SessionStorage {
  SecureSessionStorage({
    FlutterSecureStorage? secureStorage,
    this._preferences,
  }) : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const String _sessionKey = 'mealmatrx.auth.session.v1';
  static const String _onboardingKey = 'mealmatrx.onboarding.completed.v1';

  final FlutterSecureStorage _secureStorage;
  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  @override
  Future<void> saveSession(AuthSession session) async {
    final encoded = jsonEncode(session.toJson());
    try {
      await _secureStorage.write(key: _sessionKey, value: encoded);
    } catch (_) {
      final prefs = await _prefs();
      await prefs.setString(_sessionKey, encoded);
    }
  }

  @override
  Future<AuthSession?> readSession() async {
    String? raw;
    try {
      raw = await _secureStorage.read(key: _sessionKey);
    } catch (_) {
      raw = null;
    }
    if (raw == null || raw.isEmpty) {
      final prefs = await _prefs();
      raw = prefs.getString(_sessionKey);
    }
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AuthSession.fromJson(decoded);
      }
      return null;
    } catch (_) {
      await clearSession();
      return null;
    }
  }

  @override
  Future<void> clearSession() async {
    try {
      await _secureStorage.delete(key: _sessionKey);
    } catch (_) {
      // Ignore secure storage deletion errors on unsupported environments.
    }
    final prefs = await _prefs();
    await prefs.remove(_sessionKey);
  }

  @override
  Future<bool> hasCompletedOnboarding() async {
    final prefs = await _prefs();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  @override
  Future<void> setOnboardingCompleted(bool value) async {
    final prefs = await _prefs();
    await prefs.setBool(_onboardingKey, value);
  }
}

/// Deterministic in-memory storage used by widget and unit tests.
class InMemorySessionStorage implements SessionStorage {
  InMemorySessionStorage({this._onboardingCompleted = false});

  AuthSession? _session;
  bool _onboardingCompleted;

  @override
  Future<void> saveSession(AuthSession session) async {
    _session = session;
  }

  @override
  Future<AuthSession?> readSession() async => _session;

  @override
  Future<void> clearSession() async {
    _session = null;
  }

  @override
  Future<bool> hasCompletedOnboarding() async => _onboardingCompleted;

  @override
  Future<void> setOnboardingCompleted(bool value) async {
    _onboardingCompleted = value;
  }
}
