import 'package:flutter/foundation.dart';

import '../models/auth_user.dart';
import '../models/user_profile.dart';
import '../services/profile_repository.dart';

class ProfileController extends ChangeNotifier {
  ProfileController({ProfileRepository? repository})
      : _repository = repository ?? DatabaseProfileRepository();

  final ProfileRepository _repository;

  UserProfile? _profile;
  String? _loadedUserId;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _infoMessage;

  UserProfile? get profile => _profile;
  bool get hasProfile => _profile != null;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;

  void clearMessages() {
    if (_errorMessage != null || _infoMessage != null) {
      _errorMessage = null;
      _infoMessage = null;
      notifyListeners();
    }
  }

  void clearActiveUser() {
    _profile = null;
    _loadedUserId = null;
    _errorMessage = null;
    _infoMessage = null;
    _isLoading = false;
    _isSaving = false;
    notifyListeners();
  }

  Future<void> loadForUser(String userId, {bool force = false}) async {
    if (!force && _loadedUserId == userId && !_isLoading) {
      return;
    }
    _loadedUserId = userId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.getProfile(userId);
    } on ProfileRepositoryException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Could not load your profile right now.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  UserProfile buildDraftForUser(AuthUser user) {
    if (_profile != null && _profile!.userId == user.uid) {
      return _profile!;
    }
    final now = DateTime.now().toUtc();
    return UserProfile(
      userId: user.uid,
      email: user.email,
      fullName: user.displayName,
      familyName: user.familyName,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<bool> saveProfile(UserProfile draft) async {
    _isSaving = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final existing = await _repository.getProfile(draft.userId);
      if (existing == null) {
        _profile = await _repository.createProfile(draft);
        _infoMessage = 'Profile created and saved to database.';
      } else {
        _profile = await _repository.updateProfile(draft);
        _infoMessage = 'Profile changes saved.';
      }
      _loadedUserId = draft.userId;
      return true;
    } on ProfileRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Unable to save your profile. Please try again.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteProfile() async {
    final current = _profile;
    if (current == null) {
      return false;
    }
    _isSaving = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      await _repository.deleteProfile(current.userId);
      _profile = null;
      _infoMessage = 'Profile record deleted from database.';
      return true;
    } on ProfileRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Unable to delete your profile right now.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
