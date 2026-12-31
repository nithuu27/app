import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

enum ProfileErrorCode {
  alreadyExists,
  notFound,
  invalidData,
  storageError,
}

class ProfileRepositoryException implements Exception {
  const ProfileRepositoryException(this.code, this.message);

  final ProfileErrorCode code;
  final String message;

  @override
  String toString() => 'ProfileRepositoryException($code): $message';
}

abstract class ProfileRepository {
  Future<UserProfile> createProfile(UserProfile profile);
  Future<UserProfile?> getProfile(String userId);
  Future<UserProfile> updateProfile(UserProfile profile);
  Future<void> deleteProfile(String userId);
  Future<List<UserProfile>> listProfiles();
}

/// Persistent document-table database repository backed by SharedPreferences
/// (works uniformly on Android, iOS, Web, Wasm, and desktop without native
/// SQLite build setup). Records are keyed by `userId` with full CRUD semantics.
class DatabaseProfileRepository implements ProfileRepository {
  DatabaseProfileRepository({
    this._preferences,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String tableKey = 'mealmatrx.db.user_profiles.v1';

  SharedPreferences? _preferences;
  final DateTime Function() _clock;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  DateTime _nowUtc() => _clock().toUtc();

  Future<Map<String, Map<String, dynamic>>> _readTable() async {
    try {
      final prefs = await _prefs();
      final raw = prefs.getString(tableKey);
      if (raw == null || raw.isEmpty) {
        return {};
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return {};
      }
      return decoded.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value as Map)),
      );
    } catch (e) {
      throw ProfileRepositoryException(
        ProfileErrorCode.storageError,
        'Unable to read profile records from local database: $e',
      );
    }
  }

  Future<void> _writeTable(Map<String, Map<String, dynamic>> table) async {
    try {
      final prefs = await _prefs();
      await prefs.setString(tableKey, jsonEncode(table));
    } catch (e) {
      throw ProfileRepositoryException(
        ProfileErrorCode.storageError,
        'Unable to persist profile records to local database: $e',
      );
    }
  }

  void _validateRecord(UserProfile profile) {
    if (profile.userId.trim().isEmpty) {
      throw const ProfileRepositoryException(
        ProfileErrorCode.invalidData,
        'Profile user ID is required.',
      );
    }
    if (profile.fullName.trim().length < 2) {
      throw const ProfileRepositoryException(
        ProfileErrorCode.invalidData,
        'Profile full name must be at least 2 characters.',
      );
    }
  }

  @override
  Future<UserProfile> createProfile(UserProfile profile) async {
    _validateRecord(profile);
    final table = await _readTable();
    if (table.containsKey(profile.userId)) {
      throw const ProfileRepositoryException(
        ProfileErrorCode.alreadyExists,
        'A profile already exists for this user. Update it instead.',
      );
    }
    final now = _nowUtc();
    final record = profile.copyWith(createdAt: now, updatedAt: now);
    table[record.userId] = record.toJson();
    await _writeTable(table);
    return record;
  }

  @override
  Future<UserProfile?> getProfile(String userId) async {
    final trimmed = userId.trim();
    if (trimmed.isEmpty) return null;
    final table = await _readTable();
    final raw = table[trimmed];
    if (raw == null) return null;
    return UserProfile.fromJson(raw);
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    _validateRecord(profile);
    final table = await _readTable();
    final existingRaw = table[profile.userId];
    if (existingRaw == null) {
      throw const ProfileRepositoryException(
        ProfileErrorCode.notFound,
        'Cannot update a profile that does not exist yet.',
      );
    }
    final existing = UserProfile.fromJson(existingRaw);
    final updated = profile.copyWith(
      createdAt: existing.createdAt,
      updatedAt: _nowUtc(),
    );
    table[updated.userId] = updated.toJson();
    await _writeTable(table);
    return updated;
  }

  @override
  Future<void> deleteProfile(String userId) async {
    final table = await _readTable();
    if (!table.containsKey(userId)) {
      throw const ProfileRepositoryException(
        ProfileErrorCode.notFound,
        'No profile record found to delete.',
      );
    }
    table.remove(userId);
    await _writeTable(table);
  }

  @override
  Future<List<UserProfile>> listProfiles() async {
    final table = await _readTable();
    return table.values.map(UserProfile.fromJson).toList();
  }
}

/// Deterministic in-memory repository used for unit and widget tests.
class InMemoryProfileRepository implements ProfileRepository {
  InMemoryProfileRepository({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Map<String, Map<String, dynamic>> _records = {};

  DateTime _nowUtc() => _clock().toUtc();

  @override
  Future<UserProfile> createProfile(UserProfile profile) async {
    if (profile.userId.trim().isEmpty || profile.fullName.trim().length < 2) {
      throw const ProfileRepositoryException(
        ProfileErrorCode.invalidData,
        'Invalid profile record.',
      );
    }
    if (_records.containsKey(profile.userId)) {
      throw const ProfileRepositoryException(
        ProfileErrorCode.alreadyExists,
        'A profile already exists for this user.',
      );
    }
    final now = _nowUtc();
    final saved = profile.copyWith(createdAt: now, updatedAt: now);
    _records[saved.userId] = saved.toJson();
    return saved;
  }

  @override
  Future<UserProfile?> getProfile(String userId) async {
    final raw = _records[userId];
    return raw == null ? null : UserProfile.fromJson(raw);
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    final existingRaw = _records[profile.userId];
    if (existingRaw == null) {
      throw const ProfileRepositoryException(
        ProfileErrorCode.notFound,
        'Cannot update a profile that does not exist yet.',
      );
    }
    final existing = UserProfile.fromJson(existingRaw);
    final updated = profile.copyWith(
      createdAt: existing.createdAt,
      updatedAt: _nowUtc(),
    );
    _records[updated.userId] = updated.toJson();
    return updated;
  }

  @override
  Future<void> deleteProfile(String userId) async {
    if (!_records.containsKey(userId)) {
      throw const ProfileRepositoryException(
        ProfileErrorCode.notFound,
        'No profile record found to delete.',
      );
    }
    _records.remove(userId);
  }

  @override
  Future<List<UserProfile>> listProfiles() async {
    return _records.values.map(UserProfile.fromJson).toList();
  }
}
