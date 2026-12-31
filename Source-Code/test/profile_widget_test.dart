import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/providers/auth_controller.dart';
import 'package:rainwater_calculator/providers/family_controller.dart';
import 'package:rainwater_calculator/providers/meal_plan_controller.dart';
import 'package:rainwater_calculator/providers/profile_controller.dart';
import 'package:rainwater_calculator/services/auth_service.dart';
import 'package:rainwater_calculator/services/family_repository.dart';
import 'package:rainwater_calculator/services/meal_plan_repository.dart';
import 'package:rainwater_calculator/services/local_secure_auth_backend.dart';
import 'package:rainwater_calculator/services/profile_repository.dart';
import 'package:rainwater_calculator/services/session_storage.dart';

Finder _verticalScrollable() {
  return find
      .byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      )
      .last;
}

Future<void> _scrollToAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    250,
    scrollable: _verticalScrollable(),
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollToAndEnterText(
  WidgetTester tester,
  Finder finder,
  String text,
) async {
  await tester.scrollUntilVisible(
    finder,
    250,
    scrollable: _verticalScrollable(),
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Profile CRUD flow: create, persist across logout/login, edit, and delete',
      (tester) async {
    final authBackend = LocalSecureAuthBackend(
      hashIterations: 20,
      useMemoryStore: true,
    );
    final storage = InMemorySessionStorage(onboardingCompleted: true);
    final authService = AuthService(backend: authBackend, storage: storage);
    final reg = await authService.register(
      displayName: 'Meera Iyer',
      familyName: 'Iyer Family',
      email: 'meera@mealmatrx.com',
      password: 'MealMatrx@2026',
    );
    await authService.verifyEmail(
      session: reg.session,
      code: reg.devVerificationCode,
    );

    final profileRepo = InMemoryProfileRepository();
    final authController = AuthController(authService: authService);
    final profileController = ProfileController(repository: profileRepo);

    await tester.pumpWidget(
      MealMatrxApp(
        authController: authController,
        profileController: profileController,
        familyController: FamilyController(repository: InMemoryFamilyRepository()),
        mealPlanController: MealPlanController(repository: InMemoryMealPlanRepository()),
        splashDelay: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();

    // Open Profile tab -> empty state shown.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Complete your family profile'), findsOneWidget);

    // Create profile.
    await _scrollToAndTap(tester, find.byKey(const Key('create_profile_button')));
    expect(find.text('Create profile'), findsOneWidget);

    // Choose avatar preset.
    await _scrollToAndTap(tester, find.byKey(const Key('avatar_preset_sage_chef')));

    // Personal details.
    await _scrollToAndEnterText(
      tester,
      find.byKey(const Key('profile_phone')),
      '+91 98400 11223',
    );
    await _scrollToAndEnterText(
      tester,
      find.byKey(const Key('profile_weekly_budget')),
      '3500',
    );

    // Dietary preference & cuisine.
    await _scrollToAndTap(tester, find.byKey(const Key('diet_vegan')));
    await _scrollToAndTap(tester, find.byKey(const Key('cuisine_South Indian')));

    // Allergy + custom allergy.
    await _scrollToAndTap(tester, find.byKey(const Key('allergy_Peanuts')));
    await _scrollToAndEnterText(
      tester,
      find.byKey(const Key('custom_allergy_input')),
      'Mustard',
    );
    await _scrollToAndTap(tester, find.byKey(const Key('custom_allergy_add')));

    // Restriction.
    await _scrollToAndTap(
      tester,
      find.byKey(const Key('restriction_No Onion / No Garlic')),
    );

    // Nutrition goal preset.
    await _scrollToAndTap(tester, find.byKey(const Key('goal_highProtein')));

    // Save created profile.
    await _scrollToAndTap(tester, find.byKey(const Key('profile_editor_save')));

    // Verify saved data appears in Profile overview.
    expect(find.text('INR 3500/week'), findsOneWidget);
    expect(find.text('Vegan'), findsOneWidget);
    expect(find.text('Peanuts'), findsOneWidget);
    expect(find.text('Mustard'), findsOneWidget);
    expect(find.text('No Onion / No Garlic'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('2300 kcal/day'),
      200,
      scrollable: _verticalScrollable(),
    );
    expect(find.text('2300 kcal/day'), findsOneWidget);
    expect(find.text('135g protein'), findsOneWidget);

    // Edit profile.
    await _scrollToAndTap(tester, find.byKey(const Key('edit_profile_button')));
    expect(find.text('Edit profile'), findsOneWidget);

    await _scrollToAndEnterText(
      tester,
      find.byKey(const Key('profile_weekly_budget')),
      '4200',
    );
    await _scrollToAndTap(tester, find.byKey(const Key('profile_editor_save')));
    await tester.scrollUntilVisible(
      find.text('INR 4200/week'),
      -200,
      scrollable: _verticalScrollable(),
    );
    expect(find.text('INR 4200/week'), findsOneWidget);

    // Logout and sign back in -> profile record reloads from DB.
    await _scrollToAndTap(tester, find.byKey(const Key('profile_logout_button')));
    await tester.tap(find.byKey(const Key('confirm_logout_button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login_email')), 'meera@mealmatrx.com');
    await tester.enterText(find.byKey(const Key('login_password')), 'MealMatrx@2026');
    await tester.ensureVisible(find.byKey(const Key('login_submit')));
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('INR 4200/week'), findsOneWidget);
    expect(find.text('Vegan'), findsOneWidget);

    // Delete profile record.
    await _scrollToAndTap(tester, find.byKey(const Key('delete_profile_button')));
    await tester.tap(find.byKey(const Key('confirm_delete_profile_button')));
    await tester.pumpAndSettle();
    expect(find.text('Complete your family profile'), findsOneWidget);
  });
}
