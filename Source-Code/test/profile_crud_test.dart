import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/models/user_profile.dart';
import 'package:rainwater_calculator/providers/profile_controller.dart';
import 'package:rainwater_calculator/services/profile_repository.dart';
import 'package:rainwater_calculator/utils/validators.dart';
import 'package:shared_preferences/shared_preferences.dart';

UserProfile _sampleProfile({
  String userId = 'usr_1',
  String fullName = 'Priya Nair',
  DateTime? timestamp,
}) {
  final ts = timestamp ?? DateTime.utc(2026, 12, 31, 9, 0);
  return UserProfile(
    userId: userId,
    email: 'priya@mealmatrx.com',
    fullName: fullName,
    familyName: 'Nair Family',
    phone: '+91 98765 43210',
    dateOfBirth: DateTime(1992, 5, 14),
    gender: 'Female',
    householdSize: 4,
    weeklyBudget: 3200,
    currencyCode: 'INR',
    bio: 'Quick healthy weekday lunches.',
    photoBase64: base64Encode([137, 80, 78, 71]),
    dietaryStyle: DietaryStyle.vegetarian,
    cuisines: const ['South Indian', 'Traditional'],
    spiceLevel: SpiceLevel.medium,
    mealFrequency: 3,
    dislikedIngredients: const ['Bitter gourd'],
    allergies: const ['Peanuts', 'Dairy'],
    restrictions: const ['No Onion / No Garlic', 'Saturday Fasting'],
    nutritionGoals: NutritionGoals.presetFor(GoalFocus.balanced),
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  group('Profile Validators', () {
    test('validates phone, budget, and nutrition ranges', () {
      expect(Validators.optionalPhone(''), isNull);
      expect(Validators.optionalPhone('+91 98765 43210'), isNull);
      expect(Validators.optionalPhone('abc'), isNotNull);

      expect(Validators.nonNegativeAmount('2500'), isNull);
      expect(Validators.nonNegativeAmount('-5'), isNotNull);

      expect(
        Validators.intRange('2000', min: 1000, max: 5000, label: 'Calories'),
        isNull,
      );
      expect(
        Validators.intRange('300', min: 1000, max: 5000, label: 'Calories'),
        isNotNull,
      );
      expect(
        Validators.doubleRange('2.5', min: 1.0, max: 8.0, label: 'Water'),
        isNull,
      );
      expect(
        Validators.doubleRange('12.0', min: 1.0, max: 8.0, label: 'Water'),
        isNotNull,
      );
    });
  });

  group('DatabaseProfileRepository CRUD', () {
    late DateTime now;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      now = DateTime.utc(2026, 12, 31, 10, 0);
    });

    test('create, read across instances, update, and delete records', () async {
      final repo1 = DatabaseProfileRepository(clock: () => now);
      final created = await repo1.createProfile(_sampleProfile());

      expect(created.createdAt, now);
      expect(created.updatedAt, now);
      expect(created.photoBytes, hasLength(4));

      // Duplicate create rejected.
      await expectLater(
        () => repo1.createProfile(_sampleProfile()),
        throwsA(
          isA<ProfileRepositoryException>().having(
            (e) => e.code,
            'code',
            ProfileErrorCode.alreadyExists,
          ),
        ),
      );

      // Invalid profile rejected.
      await expectLater(
        () => repo1.createProfile(_sampleProfile(userId: 'usr_bad', fullName: 'A')),
        throwsA(
          isA<ProfileRepositoryException>().having(
            (e) => e.code,
            'code',
            ProfileErrorCode.invalidData,
          ),
        ),
      );

      // Second repository instance reads persisted record from database.
      final repo2 = DatabaseProfileRepository(clock: () => now);
      final loaded = await repo2.getProfile('usr_1');
      expect(loaded, isNotNull);
      expect(loaded!.fullName, 'Priya Nair');
      expect(loaded.dietaryStyle, DietaryStyle.vegetarian);
      expect(loaded.allergies, containsAll(['Peanuts', 'Dairy']));
      expect(loaded.restrictions, contains('Saturday Fasting'));
      expect(loaded.nutritionGoals.dailyCalories, 2000);
      expect(loaded.photoBase64, isNotNull);

      // Update keeps createdAt and advances updatedAt.
      final later = now.add(const Duration(hours: 2));
      final repo3 = DatabaseProfileRepository(clock: () => later);
      final updated = await repo3.updateProfile(
        loaded.copyWith(
          fullName: 'Priya Menon',
          weeklyBudget: 4000,
          dietaryStyle: DietaryStyle.vegan,
          allergies: const ['Soy'],
          nutritionGoals: NutritionGoals.presetFor(GoalFocus.highProtein),
          clearPhoto: true,
          avatarPresetId: 'olive_leaf',
        ),
      );
      expect(updated.createdAt, now);
      expect(updated.updatedAt, later);
      expect(updated.fullName, 'Priya Menon');
      expect(updated.weeklyBudget, 4000);
      expect(updated.dietaryStyle, DietaryStyle.vegan);
      expect(updated.allergies, ['Soy']);
      expect(updated.photoBase64, isNull);
      expect(updated.avatarPresetId, 'olive_leaf');
      expect(updated.nutritionGoals.dailyCalories, 2300);

      // Multi-user isolation.
      await repo3.createProfile(
        _sampleProfile(userId: 'usr_2', fullName: 'Arjun Dev'),
      );
      expect(await repo3.listProfiles(), hasLength(2));

      // Delete removes only target record.
      await repo3.deleteProfile('usr_1');
      expect(await repo3.getProfile('usr_1'), isNull);
      expect(await repo3.getProfile('usr_2'), isNotNull);

      // Deleting or updating missing record throws notFound.
      await expectLater(
        () => repo3.deleteProfile('usr_1'),
        throwsA(
          isA<ProfileRepositoryException>().having(
            (e) => e.code,
            'code',
            ProfileErrorCode.notFound,
          ),
        ),
      );
      await expectLater(
        () => repo3.updateProfile(_sampleProfile(userId: 'missing')),
        throwsA(
          isA<ProfileRepositoryException>().having(
            (e) => e.code,
            'code',
            ProfileErrorCode.notFound,
          ),
        ),
      );
    });
  });

  group('ProfileController lifecycle', () {
    test('creates, updates, clears active user without deleting DB, and deletes', () async {
      final repo = InMemoryProfileRepository();
      final controller = ProfileController(repository: repo);

      await controller.loadForUser('usr_1');
      expect(controller.hasProfile, isFalse);

      final createdOk = await controller.saveProfile(_sampleProfile());
      expect(createdOk, isTrue);
      expect(controller.profile?.fullName, 'Priya Nair');
      expect(controller.infoMessage, contains('created'));

      final updatedOk = await controller.saveProfile(
        controller.profile!.copyWith(householdSize: 6),
      );
      expect(updatedOk, isTrue);
      expect(controller.profile?.householdSize, 6);
      expect(controller.infoMessage, contains('saved'));

      // Logout clears active in-memory user while preserving DB record.
      controller.clearActiveUser();
      expect(controller.hasProfile, isFalse);

      await controller.loadForUser('usr_1', force: true);
      expect(controller.hasProfile, isTrue);
      expect(controller.profile?.householdSize, 6);

      final deletedOk = await controller.deleteProfile();
      expect(deletedOk, isTrue);
      expect(controller.hasProfile, isFalse);
      expect(await repo.getProfile('usr_1'), isNull);
    });
  });
}
