import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/family.dart';
import '../utils/validators.dart';

enum FamilyErrorCode {
  notFound,
  alreadyInFamily,
  alreadyMember,
  invalidJoinCode,
  invalidInvitation,
  invitationExpired,
  permissionDenied,
  lastAdminViolation,
  invalidData,
  storageError,
}

class FamilyRepositoryException implements Exception {
  const FamilyRepositoryException(this.code, this.message);

  final FamilyErrorCode code;
  final String message;

  @override
  String toString() => 'FamilyRepositoryException($code): $message';
}

abstract class FamilyRepository {
  /// Broadcasts an incrementing revision whenever any family, membership,
  /// invitation, or shared event record changes.
  Stream<int> get changes;

  Future<FamilyGroup> createFamily({
    required String name,
    required String creatorUserId,
    required String creatorEmail,
    required String creatorDisplayName,
    double weeklyBudget = 3500.0,
    String currencyCode = 'INR',
    String sharedNotes = '',
    MemberPreferences initialPreferences = const MemberPreferences(),
  });

  Future<FamilyGroup?> getFamilyById(String familyId);
  Future<FamilyGroup?> getFamilyForUser(String userId);

  Future<FamilyGroup> updateFamilySettings({
    required String familyId,
    required String actorUserId,
    String? name,
    double? weeklyBudget,
    String? currencyCode,
    String? sharedNotes,
  });

  Future<FamilyGroup> regenerateJoinCode({
    required String familyId,
    required String actorUserId,
  });

  Future<FamilyGroup> joinByCode({
    required String joinCode,
    required String userId,
    required String email,
    required String displayName,
    MemberPreferences initialPreferences = const MemberPreferences(),
  });

  Future<FamilyInvitation> createInvitation({
    required String familyId,
    required String actorUserId,
    required String inviteeEmail,
    FamilyRole role = FamilyRole.member,
  });

  Future<List<FamilyInvitation>> listInvitationsForFamily(String familyId);
  Future<List<FamilyInvitation>> listPendingInvitationsForEmail(String email);

  Future<FamilyGroup> acceptInvitation({
    required String invitationId,
    required String userId,
    required String email,
    required String displayName,
    MemberPreferences initialPreferences = const MemberPreferences(),
  });

  Future<void> declineInvitation({
    required String invitationId,
    required String email,
  });

  Future<void> revokeInvitation({
    required String invitationId,
    required String actorUserId,
  });

  Future<FamilyGroup> updateMemberRole({
    required String familyId,
    required String actorUserId,
    required String targetUserId,
    required FamilyRole newRole,
  });

  Future<FamilyGroup> updateMemberPreferences({
    required String familyId,
    required String actorUserId,
    required String targetUserId,
    required MemberPreferences preferences,
  });

  Future<FamilyGroup> removeMember({
    required String familyId,
    required String actorUserId,
    required String targetUserId,
  });

  Future<void> leaveFamily({
    required String familyId,
    required String userId,
  });

  Future<FamilyGroup> addSharedEvent({
    required String familyId,
    required String actorUserId,
    required String title,
    required String dayLabel,
    bool isFasting = false,
    bool isFestival = false,
  });

  Future<FamilyGroup> toggleSharedEvent({
    required String familyId,
    required String actorUserId,
    required String eventId,
    required bool enabled,
  });

  Future<FamilyGroup> deleteSharedEvent({
    required String familyId,
    required String actorUserId,
    required String eventId,
  });

  Future<void> deleteFamily({
    required String familyId,
    required String actorUserId,
  });
}

/// Shared base class implementing unique join-code generation, RBAC permission
/// checks, last-admin protection, shared data syncing, and invitation flows.
abstract class _BaseFamilyRepository implements FamilyRepository {
  _BaseFamilyRepository({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  static const String _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final Random _secureRandom = Random.secure();

  final DateTime Function() _clock;
  final StreamController<int> _changesController =
      StreamController<int>.broadcast();
  int _revision = 0;

  @override
  Stream<int> get changes => _changesController.stream;

  void _emitChange() {
    _revision += 1;
    if (!_changesController.isClosed) {
      _changesController.add(_revision);
    }
  }

  DateTime _nowUtc() => _clock().toUtc();

  Future<Map<String, Map<String, dynamic>>> readFamilies();
  Future<void> writeFamilies(Map<String, Map<String, dynamic>> table);
  Future<Map<String, Map<String, dynamic>>> readInvitations();
  Future<void> writeInvitations(Map<String, Map<String, dynamic>> table);

  String _randomId(String prefix) {
    final buffer = StringBuffer('${prefix}_');
    for (var i = 0; i < 10; i++) {
      buffer.write(_codeAlphabet[_secureRandom.nextInt(_codeAlphabet.length)]);
    }
    return buffer.toString().toLowerCase();
  }

  String _generateUniqueJoinCode(
    Map<String, Map<String, dynamic>> families,
    Map<String, Map<String, dynamic>> invitations,
  ) {
    final existing = <String>{
      ...families.values.map((f) => (f['joinCode'] as String? ?? '').toUpperCase()),
      ...invitations.values
          .map((i) => (i['inviteCode'] as String? ?? '').toUpperCase()),
    };

    for (var attempt = 0; attempt < 100; attempt++) {
      final buffer = StringBuffer('MM-');
      for (var i = 0; i < 6; i++) {
        buffer.write(_codeAlphabet[_secureRandom.nextInt(_codeAlphabet.length)]);
      }
      final candidate = buffer.toString();
      if (!existing.contains(candidate)) {
        return candidate;
      }
    }
    throw const FamilyRepositoryException(
      FamilyErrorCode.storageError,
      'Could not generate a unique family code. Please try again.',
    );
  }

  String _normalizeCode(String code) => code.trim().toUpperCase();

  FamilyGroup _requireFamily(
    Map<String, Map<String, dynamic>> families,
    String familyId,
  ) {
    final raw = families[familyId];
    if (raw == null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.notFound,
        'Family group not found.',
      );
    }
    return FamilyGroup.fromJson(raw);
  }

  FamilyMember _requireMember(FamilyGroup family, String userId) {
    final member = family.memberById(userId);
    if (member == null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'You are not a member of this family.',
      );
    }
    return member;
  }

  FamilyGroup? _findFamilyContainingUser(
    Map<String, Map<String, dynamic>> families,
    String userId,
  ) {
    for (final raw in families.values) {
      final group = FamilyGroup.fromJson(raw);
      if (group.memberById(userId) != null) {
        return group;
      }
    }
    return null;
  }

  @override
  Future<FamilyGroup> createFamily({
    required String name,
    required String creatorUserId,
    required String creatorEmail,
    required String creatorDisplayName,
    double weeklyBudget = 3500.0,
    String currencyCode = 'INR',
    String sharedNotes = '',
    MemberPreferences initialPreferences = const MemberPreferences(),
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.length < 2) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidData,
        'Family name must be at least 2 characters.',
      );
    }
    if (weeklyBudget < 0) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidData,
        'Weekly budget cannot be negative.',
      );
    }

    final families = await readFamilies();
    final invitations = await readInvitations();
    if (_findFamilyContainingUser(families, creatorUserId) != null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.alreadyInFamily,
        'You already belong to a family. Leave your current family before creating a new one.',
      );
    }

    final now = _nowUtc();
    final family = FamilyGroup(
      id: _randomId('fam'),
      name: trimmedName,
      joinCode: _generateUniqueJoinCode(families, invitations),
      weeklyBudget: weeklyBudget,
      currencyCode: currencyCode,
      sharedNotes: sharedNotes.trim(),
      createdByUserId: creatorUserId,
      members: [
        FamilyMember(
          userId: creatorUserId,
          email: Validators.normalizeEmail(creatorEmail),
          displayName: creatorDisplayName.trim(),
          role: FamilyRole.admin,
          joinedAt: now,
          updatedAt: now,
          preferences: initialPreferences,
        ),
      ],
      createdAt: now,
      updatedAt: now,
      syncVersion: 1,
    );

    families[family.id] = family.toJson();
    await writeFamilies(families);
    _emitChange();
    return family;
  }

  @override
  Future<FamilyGroup?> getFamilyById(String familyId) async {
    final families = await readFamilies();
    final raw = families[familyId];
    return raw == null ? null : FamilyGroup.fromJson(raw);
  }

  @override
  Future<FamilyGroup?> getFamilyForUser(String userId) async {
    final families = await readFamilies();
    return _findFamilyContainingUser(families, userId);
  }

  @override
  Future<FamilyGroup> updateFamilySettings({
    required String familyId,
    required String actorUserId,
    String? name,
    double? weeklyBudget,
    String? currencyCode,
    String? sharedNotes,
  }) async {
    final families = await readFamilies();
    final family = _requireFamily(families, familyId);
    final actor = _requireMember(family, actorUserId);
    if (!FamilyPermissions.canEditFamily(actor.role)) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'Only family admins can update family settings.',
      );
    }

    final nextName = name?.trim() ?? family.name;
    if (nextName.length < 2) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidData,
        'Family name must be at least 2 characters.',
      );
    }
    final nextBudget = weeklyBudget ?? family.weeklyBudget;
    if (nextBudget < 0) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidData,
        'Weekly budget cannot be negative.',
      );
    }

    final updated = family.copyWith(
      name: nextName,
      weeklyBudget: nextBudget,
      currencyCode: currencyCode ?? family.currencyCode,
      sharedNotes: sharedNotes?.trim() ?? family.sharedNotes,
      updatedAt: _nowUtc(),
      syncVersion: family.syncVersion + 1,
    );
    families[family.id] = updated.toJson();
    await writeFamilies(families);
    _emitChange();
    return updated;
  }

  @override
  Future<FamilyGroup> regenerateJoinCode({
    required String familyId,
    required String actorUserId,
  }) async {
    final families = await readFamilies();
    final invitations = await readInvitations();
    final family = _requireFamily(families, familyId);
    final actor = _requireMember(family, actorUserId);
    if (!FamilyPermissions.canManageJoinCode(actor.role)) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'Only family admins can regenerate the joining code.',
      );
    }

    final updated = family.copyWith(
      joinCode: _generateUniqueJoinCode(families, invitations),
      updatedAt: _nowUtc(),
      syncVersion: family.syncVersion + 1,
    );
    families[family.id] = updated.toJson();
    await writeFamilies(families);
    _emitChange();
    return updated;
  }

  @override
  Future<FamilyGroup> joinByCode({
    required String joinCode,
    required String userId,
    required String email,
    required String displayName,
    MemberPreferences initialPreferences = const MemberPreferences(),
  }) async {
    final normalized = _normalizeCode(joinCode);
    if (normalized.isEmpty) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidJoinCode,
        'Enter a valid family joining code.',
      );
    }

    final families = await readFamilies();
    if (_findFamilyContainingUser(families, userId) != null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.alreadyInFamily,
        'You already belong to a family.',
      );
    }

    FamilyGroup? matched;
    for (final raw in families.values) {
      final group = FamilyGroup.fromJson(raw);
      if (_normalizeCode(group.joinCode) == normalized) {
        matched = group;
        break;
      }
    }

    if (matched == null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidJoinCode,
        'No family found with that joining code.',
      );
    }

    final now = _nowUtc();
    final newMember = FamilyMember(
      userId: userId,
      email: Validators.normalizeEmail(email),
      displayName: displayName.trim(),
      role: FamilyRole.member,
      joinedAt: now,
      updatedAt: now,
      preferences: initialPreferences,
    );

    final updated = matched.copyWith(
      members: [...matched.members, newMember],
      updatedAt: now,
      syncVersion: matched.syncVersion + 1,
    );
    families[updated.id] = updated.toJson();
    await writeFamilies(families);
    _emitChange();
    return updated;
  }

  @override
  Future<FamilyInvitation> createInvitation({
    required String familyId,
    required String actorUserId,
    required String inviteeEmail,
    FamilyRole role = FamilyRole.member,
  }) async {
    final normalizedEmail = Validators.normalizeEmail(inviteeEmail);
    if (Validators.email(normalizedEmail) != null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidData,
        'Enter a valid email address to invite.',
      );
    }

    final families = await readFamilies();
    final invitations = await readInvitations();
    final family = _requireFamily(families, familyId);
    final actor = _requireMember(family, actorUserId);

    if (!FamilyPermissions.canInviteMembers(actor.role)) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'Only family admins can invite new members.',
      );
    }

    if (family.members
        .any((m) => Validators.normalizeEmail(m.email) == normalizedEmail)) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.alreadyMember,
        'This person is already a member of your family.',
      );
    }

    final now = _nowUtc();
    for (final raw in invitations.values) {
      final inv = FamilyInvitation.fromJson(raw);
      if (inv.familyId == familyId &&
          Validators.normalizeEmail(inv.email) == normalizedEmail &&
          inv.effectiveStatus(now: now) == InvitationStatus.pending) {
        throw const FamilyRepositoryException(
          FamilyErrorCode.invalidInvitation,
          'A pending invitation already exists for this email.',
        );
      }
    }

    final invitation = FamilyInvitation(
      id: _randomId('inv'),
      familyId: family.id,
      familyName: family.name,
      email: normalizedEmail,
      role: role,
      inviteCode: _generateUniqueJoinCode(families, invitations),
      invitedByUserId: actor.userId,
      invitedByName: actor.displayName,
      status: InvitationStatus.pending,
      createdAt: now,
      expiresAt: now.add(const Duration(days: 7)),
    );

    invitations[invitation.id] = invitation.toJson();
    await writeInvitations(invitations);
    _emitChange();
    return invitation;
  }

  @override
  Future<List<FamilyInvitation>> listInvitationsForFamily(
    String familyId,
  ) async {
    final invitations = await readInvitations();
    final now = _nowUtc();
    return invitations.values
        .map(FamilyInvitation.fromJson)
        .where((inv) => inv.familyId == familyId)
        .map((inv) => inv.copyWith(status: inv.effectiveStatus(now: now)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<FamilyInvitation>> listPendingInvitationsForEmail(
    String email,
  ) async {
    final normalized = Validators.normalizeEmail(email);
    final invitations = await readInvitations();
    final now = _nowUtc();
    return invitations.values
        .map(FamilyInvitation.fromJson)
        .where(
          (inv) =>
              Validators.normalizeEmail(inv.email) == normalized &&
              inv.effectiveStatus(now: now) == InvitationStatus.pending,
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<FamilyGroup> acceptInvitation({
    required String invitationId,
    required String userId,
    required String email,
    required String displayName,
    MemberPreferences initialPreferences = const MemberPreferences(),
  }) async {
    final families = await readFamilies();
    final invitations = await readInvitations();
    final rawInv = invitations[invitationId];
    if (rawInv == null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidInvitation,
        'Invitation not found.',
      );
    }

    final inv = FamilyInvitation.fromJson(rawInv);
    final now = _nowUtc();
    if (inv.effectiveStatus(now: now) == InvitationStatus.expired) {
      invitations[inv.id] = inv.copyWith(status: InvitationStatus.expired).toJson();
      await writeInvitations(invitations);
      throw const FamilyRepositoryException(
        FamilyErrorCode.invitationExpired,
        'This invitation has expired.',
      );
    }
    if (inv.status != InvitationStatus.pending) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidInvitation,
        'This invitation is no longer active.',
      );
    }
    if (Validators.normalizeEmail(inv.email) != Validators.normalizeEmail(email)) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'This invitation was sent to a different email address.',
      );
    }
    if (_findFamilyContainingUser(families, userId) != null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.alreadyInFamily,
        'Leave your current family before accepting another invitation.',
      );
    }

    final family = _requireFamily(families, inv.familyId);
    final newMember = FamilyMember(
      userId: userId,
      email: Validators.normalizeEmail(email),
      displayName: displayName.trim(),
      role: inv.role,
      joinedAt: now,
      updatedAt: now,
      preferences: initialPreferences,
    );

    final updated = family.copyWith(
      members: [...family.members, newMember],
      updatedAt: now,
      syncVersion: family.syncVersion + 1,
    );
    families[updated.id] = updated.toJson();
    invitations[inv.id] =
        inv.copyWith(status: InvitationStatus.accepted).toJson();
    await writeFamilies(families);
    await writeInvitations(invitations);
    _emitChange();
    return updated;
  }

  @override
  Future<void> declineInvitation({
    required String invitationId,
    required String email,
  }) async {
    final invitations = await readInvitations();
    final rawInv = invitations[invitationId];
    if (rawInv == null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidInvitation,
        'Invitation not found.',
      );
    }
    final inv = FamilyInvitation.fromJson(rawInv);
    if (Validators.normalizeEmail(inv.email) != Validators.normalizeEmail(email)) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'You can only decline invitations addressed to your email.',
      );
    }
    invitations[inv.id] =
        inv.copyWith(status: InvitationStatus.declined).toJson();
    await writeInvitations(invitations);
    _emitChange();
  }

  @override
  Future<void> revokeInvitation({
    required String invitationId,
    required String actorUserId,
  }) async {
    final families = await readFamilies();
    final invitations = await readInvitations();
    final rawInv = invitations[invitationId];
    if (rawInv == null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidInvitation,
        'Invitation not found.',
      );
    }
    final inv = FamilyInvitation.fromJson(rawInv);
    final family = _requireFamily(families, inv.familyId);
    final actor = _requireMember(family, actorUserId);
    if (!FamilyPermissions.canRevokeInvitation(actor.role)) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'Only family admins can revoke invitations.',
      );
    }
    invitations[inv.id] =
        inv.copyWith(status: InvitationStatus.revoked).toJson();
    await writeInvitations(invitations);
    _emitChange();
  }

  @override
  Future<FamilyGroup> updateMemberRole({
    required String familyId,
    required String actorUserId,
    required String targetUserId,
    required FamilyRole newRole,
  }) async {
    final families = await readFamilies();
    final family = _requireFamily(families, familyId);
    final actor = _requireMember(family, actorUserId);
    if (!FamilyPermissions.canChangeRoles(actor.role)) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'Only family admins can change member roles.',
      );
    }
    final target = family.memberById(targetUserId);
    if (target == null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.notFound,
        'Member not found in this family.',
      );
    }
    if (target.isAdmin &&
        newRole != FamilyRole.admin &&
        family.adminCount <= 1) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.lastAdminViolation,
        'Promote another member to Admin before demoting the last admin.',
      );
    }

    final now = _nowUtc();
    final nextMembers = family.members.map((m) {
      if (m.userId != targetUserId) return m;
      return m.copyWith(role: newRole, updatedAt: now);
    }).toList();

    final updated = family.copyWith(
      members: nextMembers,
      updatedAt: now,
      syncVersion: family.syncVersion + 1,
    );
    families[updated.id] = updated.toJson();
    await writeFamilies(families);
    _emitChange();
    return updated;
  }

  @override
  Future<FamilyGroup> updateMemberPreferences({
    required String familyId,
    required String actorUserId,
    required String targetUserId,
    required MemberPreferences preferences,
  }) async {
    final families = await readFamilies();
    final family = _requireFamily(families, familyId);
    final actor = _requireMember(family, actorUserId);
    if (!FamilyPermissions.canEditMemberPreferences(
      actorRole: actor.role,
      actorUserId: actorUserId,
      targetUserId: targetUserId,
    )) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'You can only edit your own preferences unless you are a family admin.',
      );
    }
    if (family.memberById(targetUserId) == null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.notFound,
        'Member not found in this family.',
      );
    }

    final now = _nowUtc();
    final nextMembers = family.members.map((m) {
      if (m.userId != targetUserId) return m;
      return m.copyWith(preferences: preferences, updatedAt: now);
    }).toList();

    final updated = family.copyWith(
      members: nextMembers,
      updatedAt: now,
      syncVersion: family.syncVersion + 1,
    );
    families[updated.id] = updated.toJson();
    await writeFamilies(families);
    _emitChange();
    return updated;
  }

  @override
  Future<FamilyGroup> removeMember({
    required String familyId,
    required String actorUserId,
    required String targetUserId,
  }) async {
    final families = await readFamilies();
    final family = _requireFamily(families, familyId);
    final actor = _requireMember(family, actorUserId);
    if (!FamilyPermissions.canRemoveMember(
      actorRole: actor.role,
      actorUserId: actorUserId,
      targetUserId: targetUserId,
    )) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'Only admins can remove other family members.',
      );
    }
    final target = family.memberById(targetUserId);
    if (target == null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.notFound,
        'Member not found in this family.',
      );
    }
    if (target.isAdmin && family.adminCount <= 1) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.lastAdminViolation,
        'Cannot remove the last remaining admin.',
      );
    }

    final updated = family.copyWith(
      members: family.members.where((m) => m.userId != targetUserId).toList(),
      updatedAt: _nowUtc(),
      syncVersion: family.syncVersion + 1,
    );
    families[updated.id] = updated.toJson();
    await writeFamilies(families);
    _emitChange();
    return updated;
  }

  @override
  Future<void> leaveFamily({
    required String familyId,
    required String userId,
  }) async {
    final families = await readFamilies();
    final family = _requireFamily(families, familyId);
    final member = _requireMember(family, userId);

    if (family.members.length == 1) {
      families.remove(familyId);
      await writeFamilies(families);
      _emitChange();
      return;
    }

    if (member.isAdmin && family.adminCount <= 1) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.lastAdminViolation,
        'Promote another member to Admin before leaving the family.',
      );
    }

    final updated = family.copyWith(
      members: family.members.where((m) => m.userId != userId).toList(),
      updatedAt: _nowUtc(),
      syncVersion: family.syncVersion + 1,
    );
    families[updated.id] = updated.toJson();
    await writeFamilies(families);
    _emitChange();
  }

  @override
  Future<FamilyGroup> addSharedEvent({
    required String familyId,
    required String actorUserId,
    required String title,
    required String dayLabel,
    bool isFasting = false,
    bool isFestival = false,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.length < 2) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.invalidData,
        'Event title must be at least 2 characters.',
      );
    }

    final families = await readFamilies();
    final family = _requireFamily(families, familyId);
    _requireMember(family, actorUserId);

    final now = _nowUtc();
    final event = SharedFamilyEvent(
      id: _randomId('evt'),
      title: trimmedTitle,
      dayLabel: dayLabel,
      isFasting: isFasting,
      isFestival: isFestival,
      createdByUserId: actorUserId,
      createdAt: now,
    );
    final updated = family.copyWith(
      sharedEvents: [...family.sharedEvents, event],
      updatedAt: now,
      syncVersion: family.syncVersion + 1,
    );
    families[updated.id] = updated.toJson();
    await writeFamilies(families);
    _emitChange();
    return updated;
  }

  @override
  Future<FamilyGroup> toggleSharedEvent({
    required String familyId,
    required String actorUserId,
    required String eventId,
    required bool enabled,
  }) async {
    final families = await readFamilies();
    final family = _requireFamily(families, familyId);
    _requireMember(family, actorUserId);

    final nextEvents = family.sharedEvents.map((evt) {
      if (evt.id != eventId) return evt;
      return evt.copyWith(enabled: enabled);
    }).toList();

    final updated = family.copyWith(
      sharedEvents: nextEvents,
      updatedAt: _nowUtc(),
      syncVersion: family.syncVersion + 1,
    );
    families[updated.id] = updated.toJson();
    await writeFamilies(families);
    _emitChange();
    return updated;
  }

  @override
  Future<FamilyGroup> deleteSharedEvent({
    required String familyId,
    required String actorUserId,
    required String eventId,
  }) async {
    final families = await readFamilies();
    final family = _requireFamily(families, familyId);
    final actor = _requireMember(family, actorUserId);
    final target = family.sharedEvents.where((e) => e.id == eventId).firstOrNull;
    if (target == null) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.notFound,
        'Shared event not found.',
      );
    }
    if (!actor.isAdmin && target.createdByUserId != actorUserId) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'Only admins or the event creator can remove this event.',
      );
    }

    final updated = family.copyWith(
      sharedEvents:
          family.sharedEvents.where((evt) => evt.id != eventId).toList(),
      updatedAt: _nowUtc(),
      syncVersion: family.syncVersion + 1,
    );
    families[updated.id] = updated.toJson();
    await writeFamilies(families);
    _emitChange();
    return updated;
  }

  @override
  Future<void> deleteFamily({
    required String familyId,
    required String actorUserId,
  }) async {
    final families = await readFamilies();
    final invitations = await readInvitations();
    final family = _requireFamily(families, familyId);
    final actor = _requireMember(family, actorUserId);
    if (!FamilyPermissions.canDeleteFamily(actor.role)) {
      throw const FamilyRepositoryException(
        FamilyErrorCode.permissionDenied,
        'Only family admins can delete the family.',
      );
    }

    families.remove(familyId);
    invitations.removeWhere(
      (_, raw) => raw['familyId'] == familyId,
    );
    await writeFamilies(families);
    await writeInvitations(invitations);
    _emitChange();
  }
}

class DatabaseFamilyRepository extends _BaseFamilyRepository {
  DatabaseFamilyRepository({
    this._preferences,
    super.clock,
  });

  static const String familiesTableKey = 'mealmatrx.db.families.v1';
  static const String invitationsTableKey = 'mealmatrx.db.family_invites.v1';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<Map<String, Map<String, dynamic>>> _readTable(String key) async {
    try {
      final prefs = await _prefs();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return {};
      return decoded.map(
        (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)),
      );
    } catch (e) {
      throw FamilyRepositoryException(
        FamilyErrorCode.storageError,
        'Unable to read family records: $e',
      );
    }
  }

  Future<void> _writeTable(
    String key,
    Map<String, Map<String, dynamic>> table,
  ) async {
    try {
      final prefs = await _prefs();
      await prefs.setString(key, jsonEncode(table));
    } catch (e) {
      throw FamilyRepositoryException(
        FamilyErrorCode.storageError,
        'Unable to save family records: $e',
      );
    }
  }

  @override
  Future<Map<String, Map<String, dynamic>>> readFamilies() =>
      _readTable(familiesTableKey);

  @override
  Future<void> writeFamilies(Map<String, Map<String, dynamic>> table) =>
      _writeTable(familiesTableKey, table);

  @override
  Future<Map<String, Map<String, dynamic>>> readInvitations() =>
      _readTable(invitationsTableKey);

  @override
  Future<void> writeInvitations(Map<String, Map<String, dynamic>> table) =>
      _writeTable(invitationsTableKey, table);
}

class InMemoryFamilyRepository extends _BaseFamilyRepository {
  InMemoryFamilyRepository({super.clock});

  final Map<String, Map<String, dynamic>> _families = {};
  final Map<String, Map<String, dynamic>> _invitations = {};

  @override
  Future<Map<String, Map<String, dynamic>>> readFamilies() async =>
      _families.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v)));

  @override
  Future<void> writeFamilies(Map<String, Map<String, dynamic>> table) async {
    _families
      ..clear()
      ..addAll(table);
  }

  @override
  Future<Map<String, Map<String, dynamic>>> readInvitations() async =>
      _invitations.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v)));

  @override
  Future<void> writeInvitations(Map<String, Map<String, dynamic>> table) async {
    _invitations
      ..clear()
      ..addAll(table);
  }
}
