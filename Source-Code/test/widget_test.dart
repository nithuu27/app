import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/providers/auth_controller.dart';
import 'package:rainwater_calculator/services/auth_service.dart';
import 'package:rainwater_calculator/providers/family_controller.dart';
import 'package:rainwater_calculator/providers/meal_plan_controller.dart';
import 'package:rainwater_calculator/providers/profile_controller.dart';
import 'package:rainwater_calculator/services/family_repository.dart';
import 'package:rainwater_calculator/services/local_secure_auth_backend.dart';
import 'package:rainwater_calculator/services/meal_plan_repository.dart';
import 'package:rainwater_calculator/services/profile_repository.dart';
import 'package:rainwater_calculator/services/session_storage.dart';

AuthController _buildTestController({
  bool onboardingCompleted = false,
  LocalSecureAuthBackend? backend,
  InMemorySessionStorage? storage,
}) {
  return AuthController(
    authService: AuthService(
      backend: backend ??
          LocalSecureAuthBackend(hashIterations: 20, useMemoryStore: true),
      storage:
          storage ?? InMemorySessionStorage(onboardingCompleted: onboardingCompleted),
    ),
  );
}

void main() {
  testWidgets('Full auth flow: splash -> onboarding -> register -> verify -> home -> logout -> login',
      (tester) async {
    final controller = _buildTestController();
    await tester.pumpWidget(
      MealMatrxApp(
        authController: controller,
        profileController: ProfileController(repository: InMemoryProfileRepository()),
        familyController: FamilyController(repository: InMemoryFamilyRepository()),
        mealPlanController: MealPlanController(repository: InMemoryMealPlanRepository()),
        splashDelay: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();

    // Onboarding shown on first launch.
    expect(find.text('Plan a full week in minutes'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_skip')));
    await tester.pumpAndSettle();

    // Login screen shown.
    expect(find.text('Welcome back'), findsOneWidget);

    // Go to Register screen.
    await tester.ensureVisible(find.byKey(const Key('login_go_register')));
    await tester.tap(find.byKey(const Key('login_go_register')));
    await tester.pumpAndSettle();
    expect(find.text('Create family account'), findsOneWidget);

    // Submitting empty form shows validation errors.
    await tester.ensureVisible(find.byKey(const Key('register_submit')));
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter your full name.'), findsOneWidget);
    expect(find.text('Accept the terms to continue.'), findsOneWidget);

    // Fill valid registration details.
    await tester.enterText(find.byKey(const Key('register_name')), 'Priya Nair');
    await tester.enterText(find.byKey(const Key('register_family')), 'Nair Family');
    await tester.enterText(find.byKey(const Key('register_email')), 'priya@mealmatrx.com');
    await tester.enterText(find.byKey(const Key('register_password')), 'MealMatrx@2026');
    await tester.enterText(find.byKey(const Key('register_confirm_password')), 'MealMatrx@2026');
    await tester.ensureVisible(find.byKey(const Key('register_terms')));
    await tester.tap(find.byKey(const Key('register_terms')));
    await tester.ensureVisible(find.byKey(const Key('register_submit')));
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pumpAndSettle();

    // Email verification screen shown with local verification code.
    expect(find.text('Verify your email'), findsOneWidget);
    final code = controller.devVerificationCode;
    expect(code, isNotNull);

    await tester.ensureVisible(find.byKey(const Key('verify_code_input')));
    await tester.enterText(find.byKey(const Key('verify_code_input')), code!);
    await tester.ensureVisible(find.byKey(const Key('verify_submit')));
    await tester.tap(find.byKey(const Key('verify_submit')));
    await tester.pumpAndSettle();

    // Authenticated home shell shown.
    expect(find.textContaining('Priya'), findsWidgets);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Shopping'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);
    expect(find.text('Events'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    // Navigate to Profile and Logout.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Email verified'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('profile_logout_button')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('profile_logout_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_logout_button')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('You have been signed out securely.'), findsOneWidget);

    // Subsequent login with the same account works seamlessly.
    await tester.enterText(find.byKey(const Key('login_email')), 'priya@mealmatrx.com');
    await tester.enterText(find.byKey(const Key('login_password')), 'MealMatrx@2026');
    await tester.ensureVisible(find.byKey(const Key('login_submit')));
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Priya'), findsWidgets);
  });

  testWidgets('Duplicate registration blocked and forgot/reset password flow works',
      (tester) async {
    final backend = LocalSecureAuthBackend(
      hashIterations: 20,
      useMemoryStore: true,
    );
    await backend.register(
      displayName: 'Ananya',
      email: 'ananya@mealmatrx.com',
      password: 'OldPassword@1',
    );
    final controller = _buildTestController(
      onboardingCompleted: true,
      backend: backend,
    );

    await tester.pumpWidget(
      MealMatrxApp(
        authController: controller,
        profileController: ProfileController(repository: InMemoryProfileRepository()),
        familyController: FamilyController(repository: InMemoryFamilyRepository()),
        mealPlanController: MealPlanController(repository: InMemoryMealPlanRepository()),
        splashDelay: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();

    // Attempt duplicate registration.
    await tester.ensureVisible(find.byKey(const Key('login_go_register')));
    await tester.tap(find.byKey(const Key('login_go_register')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('register_name')), 'Ananya');
    await tester.enterText(find.byKey(const Key('register_email')), 'ANANYA@mealmatrx.com');
    await tester.enterText(find.byKey(const Key('register_password')), 'NewPassword@2');
    await tester.enterText(find.byKey(const Key('register_confirm_password')), 'NewPassword@2');
    await tester.ensureVisible(find.byKey(const Key('register_terms')));
    await tester.tap(find.byKey(const Key('register_terms')));
    await tester.ensureVisible(find.byKey(const Key('register_submit')));
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pumpAndSettle();

    expect(
      find.text('An account with this email already exists. Please sign in instead.'),
      findsOneWidget,
    );

    // Return to login and open Forgot Password.
    await tester.ensureVisible(find.text('Go to Sign In'));
    await tester.tap(find.text('Go to Sign In'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('login_forgot_password')));
    await tester.tap(find.byKey(const Key('login_forgot_password')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('forgot_email')), 'ananya@mealmatrx.com');
    await tester.tap(find.byKey(const Key('forgot_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Reset password'), findsOneWidget);
    final resetCode = controller.devResetCode;
    expect(resetCode, isNotNull);

    await tester.enterText(find.byKey(const Key('reset_code')), resetCode!);
    await tester.enterText(find.byKey(const Key('reset_new_password')), 'UpdatedPass@9');
    await tester.enterText(find.byKey(const Key('reset_confirm_password')), 'UpdatedPass@9');
    await tester.ensureVisible(find.byKey(const Key('reset_submit')));
    await tester.tap(find.byKey(const Key('reset_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Password updated! Sign in with your new password.'), findsOneWidget);

    // Login with updated password routes to email verification since user was unverified.
    await tester.ensureVisible(find.byKey(const Key('login_email')));
    await tester.enterText(find.byKey(const Key('login_email')), 'ananya@mealmatrx.com');
    await tester.enterText(find.byKey(const Key('login_password')), 'UpdatedPass@9');
    await tester.ensureVisible(find.byKey(const Key('login_submit')));
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Verify your email'), findsOneWidget);
  });
}
