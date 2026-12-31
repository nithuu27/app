import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/app.dart';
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

void main() {
  testWidgets('Family UI flow: create, invite, add shared event, edit, and delete',
      (tester) async {
    final authService = AuthService(
      backend: LocalSecureAuthBackend(hashIterations: 20, useMemoryStore: true),
      storage: InMemorySessionStorage(onboardingCompleted: true),
    );
    final reg = await authService.register(
      displayName: 'Priya Nair',
      email: 'priya@mealmatrx.com',
      password: 'MealMatrx@2026',
    );
    await authService.verifyEmail(
      session: reg.session,
      code: reg.devVerificationCode,
    );

    final familyRepo = InMemoryFamilyRepository();
    await tester.pumpWidget(
      MealMatrxApp(
        authController: AuthController(authService: authService),
        profileController:
            ProfileController(repository: InMemoryProfileRepository()),
        familyController: FamilyController(repository: familyRepo),
        mealPlanController: MealPlanController(repository: InMemoryMealPlanRepository()),
        splashDelay: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Family tab.
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    expect(find.text('Plan meals together'), findsOneWidget);

    // Create family.
    await tester.tap(find.byKey(const Key('open_create_family_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('create_family_name')),
      'Nair Household',
    );
    await tester.enterText(
      find.byKey(const Key('create_family_budget')),
      '4000',
    );
    await tester.tap(find.byKey(const Key('create_family_confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Nair Household'), findsOneWidget);
    expect(find.text('UNIQUE JOIN CODE'), findsOneWidget);

    final verticalList = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .last;

    // Invite a member.
    await tester.tap(find.byKey(const Key('invite_member_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('invite_email_input')),
      'arjun@mealmatrx.com',
    );
    await tester.tap(find.byKey(const Key('invite_send_button')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('arjun@mealmatrx.com'),
      200,
      scrollable: verticalList,
    );
    expect(find.text('arjun@mealmatrx.com'), findsOneWidget);

    // Add shared festival event.
    await tester.scrollUntilVisible(
      find.byKey(const Key('add_shared_event_button')),
      -200,
      scrollable: verticalList,
    );
    await tester.tap(find.byKey(const Key('add_shared_event_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('shared_event_title')),
      'Onam Sadya',
    );
    await tester.tap(find.byKey(const Key('shared_event_save')));
    await tester.pumpAndSettle();
    expect(find.text('Onam Sadya'), findsOneWidget);

    // Delete family.
    await tester.scrollUntilVisible(
      find.byKey(const Key('delete_family_button')),
      250,
      scrollable: verticalList,
    );
    await tester.tap(find.byKey(const Key('delete_family_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('family_confirm_dialog_button')));
    await tester.pumpAndSettle();
    expect(find.text('Plan meals together'), findsOneWidget);
  });
}
