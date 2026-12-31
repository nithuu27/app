import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/family.dart';
import 'package:rainwater_calculator/models/user_profile.dart';
import 'package:rainwater_calculator/providers/auth_controller.dart';
import 'package:rainwater_calculator/providers/family_controller.dart';
import 'package:rainwater_calculator/providers/meal_plan_controller.dart';
import 'package:rainwater_calculator/providers/profile_controller.dart';
import 'package:rainwater_calculator/services/auth_service.dart';
import 'package:rainwater_calculator/services/family_repository.dart';
import 'package:rainwater_calculator/services/local_secure_auth_backend.dart';
import 'package:rainwater_calculator/services/meal_plan_repository.dart';
import 'package:rainwater_calculator/services/profile_repository.dart';
import 'package:rainwater_calculator/services/session_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DatabaseMealPlanRepository persistence', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('persists 7-day no-repeat plan and shopping list CRUD across instances', () async {
      final repo1 = DatabaseMealPlanRepository();
      final plan = await repo1.getOrCreateWeeklyPlan('fam_1');
      expect(plan.days, hasLength(7));
      expect(plan.totalMealsCount, 21);
      expect(plan.uniqueDishCount, 21);
      expect(plan.hasNoRepeats, isTrue);

      final firstMonBreakfast = plan.days.first.meals.values.first.title;
      final shuffled = await repo1.regenerateWeeklyPlan('fam_1', seed: 2);
      expect(shuffled.days.first.meals.values.first.title, isNot(firstMonBreakfast));

      final list1 = await repo1.getOrCreateShoppingList('fam_1');
      expect(list1.totalItems, 8);
      final initialDone = list1.completedItems;

      await repo1.toggleShoppingItem(
        ownerKey: 'fam_1',
        itemId: 's3',
        checked: true,
      );

      final repo2 = DatabaseMealPlanRepository();
      final reloadedPlan = await repo2.getOrCreateWeeklyPlan('fam_1');
      expect(
        reloadedPlan.days.first.meals.values.first.title,
        shuffled.days.first.meals.values.first.title,
      );

      final reloadedList = await repo2.getOrCreateShoppingList('fam_1');
      expect(reloadedList.completedItems, initialDone + 1);
    });
  });

  testWidgets('Dashboard shows real DB data, navigates across tabs, and updates live',
      (tester) async {
    final authService = AuthService(
      backend: LocalSecureAuthBackend(hashIterations: 20, useMemoryStore: true),
      storage: InMemorySessionStorage(onboardingCompleted: true),
    );
    final reg = await authService.register(
      displayName: 'Priya Nair',
      familyName: 'Nair Family',
      email: 'priya@mealmatrx.com',
      password: 'MealMatrx@2026',
    );
    await authService.verifyEmail(
      session: reg.session,
      code: reg.devVerificationCode,
    );

    final profileRepo = InMemoryProfileRepository();
    await profileRepo.createProfile(
      UserProfile(
        userId: reg.session.user.uid,
        email: reg.session.user.email,
        fullName: 'Priya Nair',
        familyName: 'Nair Family',
        weeklyBudget: 4000,
        currencyCode: 'INR',
        dietaryStyle: DietaryStyle.vegetarian,
        allergies: const ['Peanuts'],
        nutritionGoals: NutritionGoals.presetFor(GoalFocus.highProtein),
        createdAt: DateTime.utc(2026, 12, 31),
        updatedAt: DateTime.utc(2026, 12, 31),
      ),
    );

    final familyRepo = InMemoryFamilyRepository();
    await familyRepo.createFamily(
      name: 'Nair Household',
      creatorUserId: reg.session.user.uid,
      creatorEmail: reg.session.user.email,
      creatorDisplayName: 'Priya Nair',
      weeklyBudget: 5000,
      currencyCode: 'INR',
      initialPreferences: const MemberPreferences(
        dietaryStyle: DietaryStyle.vegetarian,
        allergies: ['Peanuts'],
      ),
    );

    final mealRepo = InMemoryMealPlanRepository();
    final mealCtrl = MealPlanController(repository: mealRepo);

    await tester.pumpWidget(
      MealMatrxApp(
        authController: AuthController(authService: authService),
        profileController: ProfileController(repository: profileRepo),
        familyController: FamilyController(repository: familyRepo),
        mealPlanController: mealCtrl,
        splashDelay: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();

    // User, family, budget, and shopping progress all render from DB data.
    expect(find.textContaining('Priya'), findsWidgets);
    expect(find.textContaining('NAIR HOUSEHOLD'), findsOneWidget);
    expect(find.text('3/8 picked'), findsOneWidget);
    expect(find.text('of INR 5000 target'), findsOneWidget);

    // Shuffle week updates the dashboard plan live.
    final beforeDay = mealCtrl.weeklyPlan!.days.first.meals.values.first.title;
    await tester.tap(find.byKey(const Key('dashboard_regenerate_button')));
    await tester.pumpAndSettle();
    expect(
      mealCtrl.weeklyPlan!.days.first.meals.values.first.title,
      isNot(beforeDay),
    );

    // Navigate from Shopping card to Shopping tab and check off an item.
    await tester.tap(find.byKey(const Key('dashboard_shopping_card')));
    await tester.pumpAndSettle();
    expect(find.text('Combined shopping list'), findsOneWidget);

    final itemFinder = find.byKey(const Key('shopping_item_s3'));
    await tester.scrollUntilVisible(
      itemFinder,
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.tap(itemFinder);
    await tester.pumpAndSettle();

    // Add a new shopping item.
    await tester.tap(find.byKey(const Key('shopping_add_item_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('shopping_name_input')),
      'Fresh Coconut',
    );
    await tester.tap(find.byKey(const Key('shopping_save_item_button')));
    await tester.pumpAndSettle();

    // Navigate back to Dashboard -> shopping progress reflects live DB updates!
    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    expect(find.text('4/9 picked'), findsOneWidget);

    // Navigate to Family tab via Family & safety card.
    await tester.scrollUntilVisible(
      find.byKey(const Key('dashboard_family_card')),
      250,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.tap(find.byKey(const Key('dashboard_family_card')));
    await tester.pumpAndSettle();
    expect(find.text('Family hub'), findsOneWidget);

    // Navigate to Profile via Dashboard avatar.
    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('dashboard_profile_avatar')),
      -250,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.tap(find.byKey(const Key('dashboard_profile_avatar')));
    await tester.pumpAndSettle();
    expect(find.text('Profile & nutrition'), findsOneWidget);
  });
}
