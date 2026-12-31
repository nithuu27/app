import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/auth_user.dart';
import '../models/family.dart';
import '../models/user_profile.dart';
import '../services/family_repository.dart';

class FamilyController extends ChangeNotifier {
  FamilyController({FamilyRepository? repository})
      : _repository = repository ?? DatabaseFamilyRepository() {
    _changesSub = _repository.changes.listen((_) {
      final user = _activeUser;
      if (user != null) {
        loadForUser(user, silent: true);
      }
    });
  }

  final FamilyRepository _repository;
  StreamSubscription<int>? _changesSub;

  AuthUser? _activeUser;
  FamilyGroup? _family;
  List<FamilyInvitation> _familyInvitations = const [];
  List<FamilyInvitation> _incomingInvitations = const [];
  bool _isLoading = false;
  bool _isBusy = false;
  String? _errorMessage;
  String? _infoMessage;

  FamilyGroup? get family => _family;
  bool get hasFamily => _family != null;
  List<FamilyInvitation> get familyInvitations => _familyInvitations;
  List<FamilyInvitation> get incomingInvitations => _incomingInvitations;
  bool get isLoading => _isLoading;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;

  FamilyRole? get currentRole {
    final user = _activeUser;
    if (user == null || _family == null) return null;
    return _family!.roleFor(user.uid);
  }

  bool get isCurrentUserAdmin => currentRole == FamilyRole.admin;

  void clearMessages() {
    if (_errorMessage != null || _infoMessage != null) {
      _errorMessage = null;
      _infoMessage = null;
      notifyListeners();
    }
  }

  void clearActiveUser() {
    _activeUser = null;
    _family = null;
    _familyInvitations = const [];
    _incomingInvitations = const [];
    _errorMessage = null;
    _infoMessage = null;
    _isLoading = false;
    _isBusy = false;
    notifyListeners();
  }

  Future<void> loadForUser(AuthUser user, {bool silent = false}) async {
    _activeUser = user;
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final group = await _repository.getFamilyForUser(user.uid);
      final incoming = await _repository.listPendingInvitationsForEmail(user.email);
      final outgoing = group != null
          ? await _repository.listInvitationsForFamily(group.id)
          : const <FamilyInvitation>[];

      _family = group;
      _incomingInvitations = incoming;
      _familyInvitations = outgoing;
    } on FamilyRepositoryException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Could not sync family data right now.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createFamily({
    required AuthUser user,
    required String name,
    double weeklyBudget = 3500.0,
    String currencyCode = 'INR',
    String sharedNotes = '',
    UserProfile? userProfile,
  }) async {
    return _runBusy(() async {
      final initialPrefs = userProfile != null
          ? MemberPreferences.fromUserProfile(userProfile)
          : const MemberPreferences();
      final created = await _repository.createFamily(
        name: name,
        creatorUserId: user.uid,
        creatorEmail: user.email,
        creatorDisplayName: userProfile?.fullName ?? user.displayName,
        weeklyBudget: weeklyBudget,
        currencyCode: currencyCode,
        sharedNotes: sharedNotes,
        initialPreferences: initialPrefs,
      );
      _family = created;
      _infoMessage =
          'Family "${created.name}" created. Share code ${created.joinCode} to invite members.';
      await loadForUser(user, silent: true);
    });
  }

  Future<bool> updateFamilySettings({
    required String name,
    required double weeklyBudget,
    required String currencyCode,
    required String sharedNotes,
  }) async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      _family = await _repository.updateFamilySettings(
        familyId: group.id,
        actorUserId: user.uid,
        name: name,
        weeklyBudget: weeklyBudget,
        currencyCode: currencyCode,
        sharedNotes: sharedNotes,
      );
      _infoMessage = 'Shared family settings updated.';
    });
  }

  Future<bool> regenerateJoinCode() async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      _family = await _repository.regenerateJoinCode(
        familyId: group.id,
        actorUserId: user.uid,
      );
      _infoMessage = 'New joining code generated: ${_family!.joinCode}';
    });
  }

  Future<bool> joinByCode({
    required AuthUser user,
    required String joinCode,
    UserProfile? userProfile,
  }) async {
    return _runBusy(() async {
      final initialPrefs = userProfile != null
          ? MemberPreferences.fromUserProfile(userProfile)
          : const MemberPreferences();
      _family = await _repository.joinByCode(
        joinCode: joinCode,
        userId: user.uid,
        email: user.email,
        displayName: userProfile?.fullName ?? user.displayName,
        initialPreferences: initialPrefs,
      );
      _infoMessage = 'Joined "${_family!.name}" successfully!';
      await loadForUser(user, silent: true);
    });
  }

  Future<bool> inviteMember({
    required String email,
    FamilyRole role = FamilyRole.member,
  }) async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      final invitation = await _repository.createInvitation(
        familyId: group.id,
        actorUserId: user.uid,
        inviteeEmail: email,
        role: role,
      );
      _familyInvitations =
          await _repository.listInvitationsForFamily(group.id);
      _infoMessage =
          'Invitation sent to ${invitation.email} (${invitation.role.label}).';
    });
  }

  Future<bool> acceptInvitation({
    required AuthUser user,
    required FamilyInvitation invitation,
    UserProfile? userProfile,
  }) async {
    return _runBusy(() async {
      final initialPrefs = userProfile != null
          ? MemberPreferences.fromUserProfile(userProfile)
          : const MemberPreferences();
      _family = await _repository.acceptInvitation(
        invitationId: invitation.id,
        userId: user.uid,
        email: user.email,
        displayName: userProfile?.fullName ?? user.displayName,
        initialPreferences: initialPrefs,
      );
      _infoMessage = 'Welcome to "${_family!.name}"!';
      await loadForUser(user, silent: true);
    });
  }

  Future<bool> declineInvitation({
    required AuthUser user,
    required FamilyInvitation invitation,
  }) async {
    return _runBusy(() async {
      await _repository.declineInvitation(
        invitationId: invitation.id,
        email: user.email,
      );
      _incomingInvitations =
          await _repository.listPendingInvitationsForEmail(user.email);
      _infoMessage = 'Invitation declined.';
    });
  }

  Future<bool> revokeInvitation(String invitationId) async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      await _repository.revokeInvitation(
        invitationId: invitationId,
        actorUserId: user.uid,
      );
      _familyInvitations =
          await _repository.listInvitationsForFamily(group.id);
      _infoMessage = 'Invitation revoked.';
    });
  }

  Future<bool> updateMemberRole({
    required String targetUserId,
    required FamilyRole newRole,
  }) async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      _family = await _repository.updateMemberRole(
        familyId: group.id,
        actorUserId: user.uid,
        targetUserId: targetUserId,
        newRole: newRole,
      );
      _infoMessage = 'Member role updated to ${newRole.label}.';
    });
  }

  Future<bool> updateMemberPreferences({
    required String targetUserId,
    required MemberPreferences preferences,
  }) async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      _family = await _repository.updateMemberPreferences(
        familyId: group.id,
        actorUserId: user.uid,
        targetUserId: targetUserId,
        preferences: preferences,
      );
      _infoMessage = 'Individual preferences synced with family.';
    });
  }

  Future<bool> removeMember(String targetUserId) async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      _family = await _repository.removeMember(
        familyId: group.id,
        actorUserId: user.uid,
        targetUserId: targetUserId,
      );
      _infoMessage = 'Member removed from family.';
    });
  }

  Future<bool> leaveFamily() async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      await _repository.leaveFamily(
        familyId: group.id,
        userId: user.uid,
      );
      _family = null;
      _familyInvitations = const [];
      _infoMessage = 'You left "${group.name}".';
      await loadForUser(user, silent: true);
    });
  }

  Future<bool> addSharedEvent({
    required String title,
    required String dayLabel,
    bool isFasting = false,
    bool isFestival = false,
  }) async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      _family = await _repository.addSharedEvent(
        familyId: group.id,
        actorUserId: user.uid,
        title: title,
        dayLabel: dayLabel,
        isFasting: isFasting,
        isFestival: isFestival,
      );
      _infoMessage = 'Shared event "$title" added.';
    });
  }

  Future<bool> toggleSharedEvent({
    required String eventId,
    required bool enabled,
  }) async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      _family = await _repository.toggleSharedEvent(
        familyId: group.id,
        actorUserId: user.uid,
        eventId: eventId,
        enabled: enabled,
      );
    });
  }

  Future<bool> deleteSharedEvent(String eventId) async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      _family = await _repository.deleteSharedEvent(
        familyId: group.id,
        actorUserId: user.uid,
        eventId: eventId,
      );
      _infoMessage = 'Shared event removed.';
    });
  }

  Future<bool> deleteFamily() async {
    final user = _activeUser;
    final group = _family;
    if (user == null || group == null) return false;

    return _runBusy(() async {
      await _repository.deleteFamily(
        familyId: group.id,
        actorUserId: user.uid,
      );
      _family = null;
      _familyInvitations = const [];
      _infoMessage = 'Family deleted.';
      await loadForUser(user, silent: true);
    });
  }

  Future<bool> _runBusy(Future<void> Function() action) async {
    _isBusy = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FamilyRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _changesSub?.cancel();
    super.dispose();
  }
}
