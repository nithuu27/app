import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/models/auth_user.dart';
import 'package:rainwater_calculator/models/family.dart';
import 'package:rainwater_calculator/models/user_profile.dart';
import 'package:rainwater_calculator/providers/family_controller.dart';
import 'package:rainwater_calculator/services/family_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

AuthUser _user(String id, String name, String email) => AuthUser(
      uid: id,
      email: email,
      displayName: name,
      emailVerified: true,
      createdAt: DateTime.utc(2026, 12, 31, 9, 0),
    );

void main() {
  group('DatabaseFamilyRepository membership & permissions', () {
    late DateTime now;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      now = DateTime.utc(2026, 12, 31, 10, 0);
    });

    test('creates unique join codes, supports join/regenerate, and persists across instances', () async {
      final repo1 = DatabaseFamilyRepository(clock: () => now);
      final famA = await repo1.createFamily(
        name: 'Nair Family',
        creatorUserId: 'u_admin',
        creatorEmail: 'admin@mealmatrx.com',
        creatorDisplayName: 'Priya Nair',
        weeklyBudget: 3500,
        initialPreferences: const MemberPreferences(
          dietaryStyle: DietaryStyle.vegetarian,
          allergies: ['Peanuts'],
          restrictions: ['Saturday Fasting'],
          dailyCalories: 2000,
        ),
      );
      final famB = await repo1.createFamily(
        name: 'Iyer Family',
        creatorUserId: 'u_other',
        creatorEmail: 'other@mealmatrx.com',
        creatorDisplayName: 'Karthik Iyer',
      );

      expect(famA.joinCode, startsWith('MM-'));
      expect(famA.joinCode, isNot(equals(famB.joinCode)));
      expect(famA.isAdmin('u_admin'), isTrue);

      // Cannot create a second family while already in one.
      await expectLater(
        () => repo1.createFamily(
          name: 'Second Home',
          creatorUserId: 'u_admin',
          creatorEmail: 'admin@mealmatrx.com',
          creatorDisplayName: 'Priya Nair',
        ),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.alreadyInFamily,
          ),
        ),
      );

      // Regenerate join code: old code rejected, new code works.
      final oldCode = famA.joinCode;
      final regen = await repo1.regenerateJoinCode(
        familyId: famA.id,
        actorUserId: 'u_admin',
      );
      expect(regen.joinCode, isNot(equals(oldCode)));

      await expectLater(
        () => repo1.joinByCode(
          joinCode: oldCode,
          userId: 'u_mem',
          email: 'member@mealmatrx.com',
          displayName: 'Arjun Nair',
        ),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.invalidJoinCode,
          ),
        ),
      );

      // Join using fresh instance to prove DB persistence.
      final repo2 = DatabaseFamilyRepository(clock: () => now);
      final joined = await repo2.joinByCode(
        joinCode: regen.joinCode.toLowerCase(),
        userId: 'u_mem',
        email: 'member@mealmatrx.com',
        displayName: 'Arjun Nair',
        initialPreferences: const MemberPreferences(
          dietaryStyle: DietaryStyle.vegan,
          allergies: ['Dairy'],
          dailyCalories: 2400,
        ),
      );
      expect(joined.memberCount, 2);
      expect(joined.roleFor('u_mem'), FamilyRole.member);
      expect(joined.combinedAllergies, ['Dairy', 'Peanuts']);
      expect(joined.averageDailyCalories, 2200);
    });

    test('enforces admin/member RBAC permissions and last-admin protection', () async {
      final repo = DatabaseFamilyRepository(clock: () => now);
      final fam = await repo.createFamily(
        name: 'Patel Home',
        creatorUserId: 'u_admin',
        creatorEmail: 'admin@patel.com',
        creatorDisplayName: 'Meera Patel',
      );
      await repo.joinByCode(
        joinCode: fam.joinCode,
        userId: 'u_mem',
        email: 'dev@patel.com',
        displayName: 'Dev Patel',
      );

      // Member denied admin actions.
      await expectLater(
        () => repo.updateFamilySettings(
          familyId: fam.id,
          actorUserId: 'u_mem',
          name: 'Hacked',
        ),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.permissionDenied,
          ),
        ),
      );
      await expectLater(
        () => repo.createInvitation(
          familyId: fam.id,
          actorUserId: 'u_mem',
          inviteeEmail: 'x@patel.com',
        ),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.permissionDenied,
          ),
        ),
      );
      await expectLater(
        () => repo.updateMemberPreferences(
          familyId: fam.id,
          actorUserId: 'u_mem',
          targetUserId: 'u_admin',
          preferences: const MemberPreferences(dietaryStyle: DietaryStyle.jain),
        ),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.permissionDenied,
          ),
        ),
      );
      await expectLater(
        () => repo.deleteFamily(familyId: fam.id, actorUserId: 'u_mem'),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.permissionDenied,
          ),
        ),
      );

      // Last admin cannot demote self or leave while another member exists.
      await expectLater(
        () => repo.updateMemberRole(
          familyId: fam.id,
          actorUserId: 'u_admin',
          targetUserId: 'u_admin',
          newRole: FamilyRole.member,
        ),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.lastAdminViolation,
          ),
        ),
      );
      await expectLater(
        () => repo.leaveFamily(familyId: fam.id, userId: 'u_admin'),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.lastAdminViolation,
          ),
        ),
      );

      // Promote member -> now original admin can leave cleanly.
      final promoted = await repo.updateMemberRole(
        familyId: fam.id,
        actorUserId: 'u_admin',
        targetUserId: 'u_mem',
        newRole: FamilyRole.admin,
      );
      expect(promoted.isAdmin('u_mem'), isTrue);

      await repo.leaveFamily(familyId: fam.id, userId: 'u_admin');
      final afterLeave = await repo.getFamilyById(fam.id);
      expect(afterLeave!.memberCount, 1);
      expect(afterLeave.isAdmin('u_mem'), isTrue);
    });

    test('handles invitations: create, duplicate guard, accept, decline, revoke, and expiry', () async {
      final repo = DatabaseFamilyRepository(clock: () => now);
      final fam = await repo.createFamily(
        name: 'Menon Family',
        creatorUserId: 'u_admin',
        creatorEmail: 'admin@menon.com',
        creatorDisplayName: 'Riya Menon',
      );

      final inv1 = await repo.createInvitation(
        familyId: fam.id,
        actorUserId: 'u_admin',
        inviteeEmail: 'spouse@menon.com',
        role: FamilyRole.admin,
      );

      // Duplicate pending invite blocked.
      await expectLater(
        () => repo.createInvitation(
          familyId: fam.id,
          actorUserId: 'u_admin',
          inviteeEmail: 'SPOUSE@menon.com',
        ),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.invalidInvitation,
          ),
        ),
      );

      // Wrong email cannot accept.
      await expectLater(
        () => repo.acceptInvitation(
          invitationId: inv1.id,
          userId: 'u_wrong',
          email: 'stranger@menon.com',
          displayName: 'Stranger',
        ),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.permissionDenied,
          ),
        ),
      );

      // Valid accept joins with invited admin role.
      final joined = await repo.acceptInvitation(
        invitationId: inv1.id,
        userId: 'u_spouse',
        email: 'spouse@menon.com',
        displayName: 'Aarav Menon',
      );
      expect(joined.isAdmin('u_spouse'), isTrue);

      // Expiry test.
      final inv2 = await repo.createInvitation(
        familyId: fam.id,
        actorUserId: 'u_admin',
        inviteeEmail: 'grandma@menon.com',
      );
      now = now.add(const Duration(days: 8));
      await expectLater(
        () => repo.acceptInvitation(
          invitationId: inv2.id,
          userId: 'u_gm',
          email: 'grandma@menon.com',
          displayName: 'Amma',
        ),
        throwsA(
          isA<FamilyRepositoryException>().having(
            (e) => e.code,
            'code',
            FamilyErrorCode.invitationExpired,
          ),
        ),
      );

      // Revoke test.
      final inv3 = await repo.createInvitation(
        familyId: fam.id,
        actorUserId: 'u_admin',
        inviteeEmail: 'cousin@menon.com',
      );
      await repo.revokeInvitation(
        invitationId: inv3.id,
        actorUserId: 'u_admin',
      );
      final list = await repo.listInvitationsForFamily(fam.id);
      expect(
        list.firstWhere((i) => i.id == inv3.id).status,
        InvitationStatus.revoked,
      );
    });
  });

  group('FamilyController live synchronization', () {
    test('syncs shared settings, events, and individual preferences across members', () async {
      final repo = InMemoryFamilyRepository();
      final adminUser = _user('u_admin', 'Priya', 'priya@fam.com');
      final memberUser = _user('u_mem', 'Arjun', 'arjun@fam.com');

      final adminCtrl = FamilyController(repository: repo);
      final memberCtrl = FamilyController(repository: repo);
      addTearDown(() {
        adminCtrl.dispose();
        memberCtrl.dispose();
      });

      await adminCtrl.createFamily(
        user: adminUser,
        name: 'Sync Family',
        weeklyBudget: 3000,
      );
      await memberCtrl.joinByCode(
        user: memberUser,
        joinCode: adminCtrl.family!.joinCode,
      );

      // Give broadcast stream microtasks a turn to sync.
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(adminCtrl.family!.memberCount, 2);
      expect(memberCtrl.family!.memberCount, 2);

      // Admin updates shared budget & adds festival event -> member receives sync.
      await adminCtrl.updateFamilySettings(
        name: 'Sync Family',
        weeklyBudget: 4500,
        currencyCode: 'INR',
        sharedNotes: 'Sunday feast prep',
      );
      await adminCtrl.addSharedEvent(
        title: 'Diwali Dinner',
        dayLabel: 'Sun',
        isFestival: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(memberCtrl.family!.weeklyBudget, 4500);
      expect(memberCtrl.family!.sharedNotes, 'Sunday feast prep');
      expect(memberCtrl.family!.sharedEvents.single.title, 'Diwali Dinner');

      // Member updates own allergy -> admin sees updated household allergy guard.
      await memberCtrl.updateMemberPreferences(
        targetUserId: memberUser.uid,
        preferences: const MemberPreferences(
          dietaryStyle: DietaryStyle.vegan,
          allergies: ['Tree Nuts'],
          restrictions: ['Gluten-Free'],
          dailyCalories: 2200,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(adminCtrl.family!.combinedAllergies, contains('Tree Nuts'));
      expect(adminCtrl.family!.combinedRestrictions, contains('Gluten-Free'));
      expect(adminCtrl.family!.syncVersion, memberCtrl.family!.syncVersion);
    });
  });
}
