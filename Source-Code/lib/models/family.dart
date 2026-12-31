import 'user_profile.dart';

enum FamilyRole {
  admin('Admin'),
  member('Member');

  const FamilyRole(this.label);
  final String label;

  static FamilyRole fromName(String? value) {
    return FamilyRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => FamilyRole.member,
    );
  }
}

enum InvitationStatus {
  pending('Pending'),
  accepted('Accepted'),
  declined('Declined'),
  revoked('Revoked'),
  expired('Expired');

  const InvitationStatus(this.label);
  final String label;

  static InvitationStatus fromName(String? value) {
    return InvitationStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => InvitationStatus.pending,
    );
  }
}

/// Centralized RBAC permission helpers enforced by both repository and UI.
abstract final class FamilyPermissions {
  static bool canEditFamily(FamilyRole role) => role == FamilyRole.admin;
  static bool canManageJoinCode(FamilyRole role) => role == FamilyRole.admin;
  static bool canInviteMembers(FamilyRole role) => role == FamilyRole.admin;
  static bool canRevokeInvitation(FamilyRole role) => role == FamilyRole.admin;
  static bool canChangeRoles(FamilyRole role) => role == FamilyRole.admin;
  static bool canRemoveMember({
    required FamilyRole actorRole,
    required String actorUserId,
    required String targetUserId,
  }) =>
      actorRole == FamilyRole.admin && actorUserId != targetUserId;

  static bool canDeleteFamily(FamilyRole role) => role == FamilyRole.admin;

  static bool canEditMemberPreferences({
    required FamilyRole actorRole,
    required String actorUserId,
    required String targetUserId,
  }) =>
      actorRole == FamilyRole.admin || actorUserId == targetUserId;
}

class MemberPreferences {
  const MemberPreferences({
    this.dietaryStyle = DietaryStyle.vegetarian,
    this.spiceLevel = SpiceLevel.medium,
    this.cuisines = const [],
    this.allergies = const [],
    this.restrictions = const [],
    this.dislikedIngredients = const [],
    this.dailyCalories = 2000,
  });

  final DietaryStyle dietaryStyle;
  final SpiceLevel spiceLevel;
  final List<String> cuisines;
  final List<String> allergies;
  final List<String> restrictions;
  final List<String> dislikedIngredients;
  final int dailyCalories;

  factory MemberPreferences.fromUserProfile(UserProfile profile) {
    return MemberPreferences(
      dietaryStyle: profile.dietaryStyle,
      spiceLevel: profile.spiceLevel,
      cuisines: List<String>.from(profile.cuisines),
      allergies: List<String>.from(profile.allergies),
      restrictions: List<String>.from(profile.restrictions),
      dislikedIngredients: List<String>.from(profile.dislikedIngredients),
      dailyCalories: profile.nutritionGoals.dailyCalories,
    );
  }

  MemberPreferences copyWith({
    DietaryStyle? dietaryStyle,
    SpiceLevel? spiceLevel,
    List<String>? cuisines,
    List<String>? allergies,
    List<String>? restrictions,
    List<String>? dislikedIngredients,
    int? dailyCalories,
  }) {
    return MemberPreferences(
      dietaryStyle: dietaryStyle ?? this.dietaryStyle,
      spiceLevel: spiceLevel ?? this.spiceLevel,
      cuisines: cuisines ?? this.cuisines,
      allergies: allergies ?? this.allergies,
      restrictions: restrictions ?? this.restrictions,
      dislikedIngredients: dislikedIngredients ?? this.dislikedIngredients,
      dailyCalories: dailyCalories ?? this.dailyCalories,
    );
  }

  Map<String, dynamic> toJson() => {
        'dietaryStyle': dietaryStyle.name,
        'spiceLevel': spiceLevel.name,
        'cuisines': cuisines,
        'allergies': allergies,
        'restrictions': restrictions,
        'dislikedIngredients': dislikedIngredients,
        'dailyCalories': dailyCalories,
      };

  factory MemberPreferences.fromJson(Map<String, dynamic> json) {
    return MemberPreferences(
      dietaryStyle: DietaryStyle.fromName(json['dietaryStyle'] as String?),
      spiceLevel: SpiceLevel.fromName(json['spiceLevel'] as String?),
      cuisines: _stringList(json['cuisines']),
      allergies: _stringList(json['allergies']),
      restrictions: _stringList(json['restrictions']),
      dislikedIngredients: _stringList(json['dislikedIngredients']),
      dailyCalories: (json['dailyCalories'] as num?)?.round() ?? 2000,
    );
  }
}

class FamilyMember {
  const FamilyMember({
    required this.userId,
    required this.email,
    required this.displayName,
    required this.role,
    required this.joinedAt,
    required this.updatedAt,
    this.preferences = const MemberPreferences(),
  });

  final String userId;
  final String email;
  final String displayName;
  final FamilyRole role;
  final DateTime joinedAt;
  final DateTime updatedAt;
  final MemberPreferences preferences;

  bool get isAdmin => role == FamilyRole.admin;

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return email.isNotEmpty ? email[0].toUpperCase() : 'M';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  FamilyMember copyWith({
    String? userId,
    String? email,
    String? displayName,
    FamilyRole? role,
    DateTime? joinedAt,
    DateTime? updatedAt,
    MemberPreferences? preferences,
  }) {
    return FamilyMember(
      userId: userId ?? this.userId,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      joinedAt: joinedAt ?? this.joinedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      preferences: preferences ?? this.preferences,
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'email': email,
        'displayName': displayName,
        'role': role.name,
        'joinedAt': joinedAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'preferences': preferences.toJson(),
      };

  factory FamilyMember.fromJson(Map<String, dynamic> json) {
    final prefsRaw = json['preferences'];
    final now = DateTime.now().toUtc();
    return FamilyMember(
      userId: json['userId'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      role: FamilyRole.fromName(json['role'] as String?),
      joinedAt:
          DateTime.tryParse(json['joinedAt'] as String? ?? '')?.toUtc() ?? now,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toUtc() ?? now,
      preferences: prefsRaw is Map<String, dynamic>
          ? MemberPreferences.fromJson(prefsRaw)
          : const MemberPreferences(),
    );
  }
}

class FamilyInvitation {
  const FamilyInvitation({
    required this.id,
    required this.familyId,
    required this.familyName,
    required this.email,
    required this.role,
    required this.inviteCode,
    required this.invitedByUserId,
    required this.invitedByName,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;
  final String familyId;
  final String familyName;
  final String email;
  final FamilyRole role;
  final String inviteCode;
  final String invitedByUserId;
  final String invitedByName;
  final InvitationStatus status;
  final DateTime createdAt;
  final DateTime expiresAt;

  bool isExpired({DateTime? now}) {
    final current = (now ?? DateTime.now()).toUtc();
    return !expiresAt.toUtc().isAfter(current);
  }

  InvitationStatus effectiveStatus({DateTime? now}) {
    if (status == InvitationStatus.pending && isExpired(now: now)) {
      return InvitationStatus.expired;
    }
    return status;
  }

  FamilyInvitation copyWith({
    InvitationStatus? status,
  }) {
    return FamilyInvitation(
      id: id,
      familyId: familyId,
      familyName: familyName,
      email: email,
      role: role,
      inviteCode: inviteCode,
      invitedByUserId: invitedByUserId,
      invitedByName: invitedByName,
      status: status ?? this.status,
      createdAt: createdAt,
      expiresAt: expiresAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'familyId': familyId,
        'familyName': familyName,
        'email': email,
        'role': role.name,
        'inviteCode': inviteCode,
        'invitedByUserId': invitedByUserId,
        'invitedByName': invitedByName,
        'status': status.name,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };

  factory FamilyInvitation.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now().toUtc();
    return FamilyInvitation(
      id: json['id'] as String? ?? '',
      familyId: json['familyId'] as String? ?? '',
      familyName: json['familyName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: FamilyRole.fromName(json['role'] as String?),
      inviteCode: json['inviteCode'] as String? ?? '',
      invitedByUserId: json['invitedByUserId'] as String? ?? '',
      invitedByName: json['invitedByName'] as String? ?? '',
      status: InvitationStatus.fromName(json['status'] as String?),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ?? now,
      expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? '')?.toUtc() ??
          now.add(const Duration(days: 7)),
    );
  }
}

class SharedFamilyEvent {
  const SharedFamilyEvent({
    required this.id,
    required this.title,
    required this.dayLabel,
    this.isFasting = false,
    this.isFestival = false,
    this.enabled = true,
    required this.createdByUserId,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String dayLabel;
  final bool isFasting;
  final bool isFestival;
  final bool enabled;
  final String createdByUserId;
  final DateTime createdAt;

  SharedFamilyEvent copyWith({bool? enabled}) {
    return SharedFamilyEvent(
      id: id,
      title: title,
      dayLabel: dayLabel,
      isFasting: isFasting,
      isFestival: isFestival,
      enabled: enabled ?? this.enabled,
      createdByUserId: createdByUserId,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dayLabel': dayLabel,
        'isFasting': isFasting,
        'isFestival': isFestival,
        'enabled': enabled,
        'createdByUserId': createdByUserId,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory SharedFamilyEvent.fromJson(Map<String, dynamic> json) {
    return SharedFamilyEvent(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      dayLabel: json['dayLabel'] as String? ?? 'Sun',
      isFasting: json['isFasting'] as bool? ?? false,
      isFestival: json['isFestival'] as bool? ?? false,
      enabled: json['enabled'] as bool? ?? true,
      createdByUserId: json['createdByUserId'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
    );
  }
}

class FamilyGroup {
  const FamilyGroup({
    required this.id,
    required this.name,
    required this.joinCode,
    this.weeklyBudget = 3500.0,
    this.currencyCode = 'INR',
    this.sharedNotes = '',
    required this.createdByUserId,
    required this.members,
    this.sharedEvents = const [],
    required this.createdAt,
    required this.updatedAt,
    this.syncVersion = 1,
    this.schemaVersion = currentSchemaVersion,
  });

  static const int currentSchemaVersion = 1;

  final String id;
  final String name;
  final String joinCode;
  final double weeklyBudget;
  final String currencyCode;
  final String sharedNotes;
  final String createdByUserId;
  final List<FamilyMember> members;
  final List<SharedFamilyEvent> sharedEvents;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int syncVersion;
  final int schemaVersion;

  int get memberCount => members.length;
  int get adminCount => members.where((m) => m.isAdmin).length;

  FamilyMember? memberById(String userId) {
    for (final member in members) {
      if (member.userId == userId) return member;
    }
    return null;
  }

  FamilyRole? roleFor(String userId) => memberById(userId)?.role;

  bool isAdmin(String userId) => roleFor(userId) == FamilyRole.admin;

  /// Combined allergy safety list across every member in the household.
  List<String> get combinedAllergies {
    final set = <String>{};
    for (final member in members) {
      set.addAll(member.preferences.allergies);
    }
    return set.toList()..sort();
  }

  /// Combined dietary & fasting restrictions across the household.
  List<String> get combinedRestrictions {
    final set = <String>{};
    for (final member in members) {
      set.addAll(member.preferences.restrictions);
    }
    return set.toList()..sort();
  }

  /// Combined cuisine preferences across the household.
  List<String> get combinedCuisines {
    final set = <String>{};
    for (final member in members) {
      set.addAll(member.preferences.cuisines);
    }
    return set.toList()..sort();
  }

  int get averageDailyCalories {
    if (members.isEmpty) return 2000;
    final total = members.fold<int>(
      0,
      (sum, member) => sum + member.preferences.dailyCalories,
    );
    return (total / members.length).round();
  }

  FamilyGroup copyWith({
    String? id,
    String? name,
    String? joinCode,
    double? weeklyBudget,
    String? currencyCode,
    String? sharedNotes,
    String? createdByUserId,
    List<FamilyMember>? members,
    List<SharedFamilyEvent>? sharedEvents,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? syncVersion,
    int? schemaVersion,
  }) {
    return FamilyGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      joinCode: joinCode ?? this.joinCode,
      weeklyBudget: weeklyBudget ?? this.weeklyBudget,
      currencyCode: currencyCode ?? this.currencyCode,
      sharedNotes: sharedNotes ?? this.sharedNotes,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      members: members ?? this.members,
      sharedEvents: sharedEvents ?? this.sharedEvents,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncVersion: syncVersion ?? this.syncVersion,
      schemaVersion: schemaVersion ?? this.schemaVersion,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'joinCode': joinCode,
        'weeklyBudget': weeklyBudget,
        'currencyCode': currencyCode,
        'sharedNotes': sharedNotes,
        'createdByUserId': createdByUserId,
        'members': members.map((m) => m.toJson()).toList(),
        'sharedEvents': sharedEvents.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'syncVersion': syncVersion,
        'schemaVersion': schemaVersion,
      };

  factory FamilyGroup.fromJson(Map<String, dynamic> json) {
    final membersRaw = json['members'] as List<dynamic>? ?? const [];
    final eventsRaw = json['sharedEvents'] as List<dynamic>? ?? const [];
    final now = DateTime.now().toUtc();
    return FamilyGroup(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      joinCode: json['joinCode'] as String? ?? '',
      weeklyBudget: (json['weeklyBudget'] as num?)?.toDouble() ?? 3500.0,
      currencyCode: json['currencyCode'] as String? ?? 'INR',
      sharedNotes: json['sharedNotes'] as String? ?? '',
      createdByUserId: json['createdByUserId'] as String? ?? '',
      members: membersRaw
          .map((item) =>
              FamilyMember.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      sharedEvents: eventsRaw
          .map((item) => SharedFamilyEvent.fromJson(
              Map<String, dynamic>.from(item as Map)))
          .toList(),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ?? now,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toUtc() ?? now,
      syncVersion: (json['syncVersion'] as num?)?.round() ?? 1,
      schemaVersion:
          (json['schemaVersion'] as num?)?.round() ?? currentSchemaVersion,
    );
  }
}

List<String> _stringList(Object? raw) {
  if (raw is! List) return const [];
  return raw.map((item) => item.toString()).where((s) => s.isNotEmpty).toList();
}
