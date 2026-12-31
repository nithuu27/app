import 'package:material_ui/material_ui.dart';

import 'providers/auth_controller.dart';
import 'providers/family_controller.dart';
import 'providers/meal_plan_controller.dart';
import 'providers/profile_controller.dart';
import 'routes/app_routes.dart';
import 'screens/auth/email_verification_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/onboarding_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/reset_password_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/home/home_shell.dart';
import 'theme/app_theme.dart';

class MealMatrxApp extends StatefulWidget {
  const MealMatrxApp({
    super.key,
    this.authController,
    this.profileController,
    this.familyController,
    this.mealPlanController,
    this.splashDelay = const Duration(milliseconds: 650),
  });

  final AuthController? authController;
  final ProfileController? profileController;
  final FamilyController? familyController;
  final MealPlanController? mealPlanController;
  final Duration splashDelay;

  @override
  State<MealMatrxApp> createState() => _MealMatrxAppState();
}

class _MealMatrxAppState extends State<MealMatrxApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final AuthController _authController;
  late final bool _ownsController;
  late final ProfileController _profileController;
  late final bool _ownsProfileController;
  late final FamilyController _familyController;
  late final bool _ownsFamilyController;
  late final MealPlanController _mealPlanController;
  late final bool _ownsMealPlanController;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.authController == null;
    _authController = widget.authController ?? AuthController();
    _ownsProfileController = widget.profileController == null;
    _profileController = widget.profileController ?? ProfileController();
    _ownsFamilyController = widget.familyController == null;
    _familyController = widget.familyController ?? FamilyController();
    _ownsMealPlanController = widget.mealPlanController == null;
    _mealPlanController = widget.mealPlanController ?? MealPlanController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _authController.dispose();
    }
    if (_ownsProfileController) {
      _profileController.dispose();
    }
    if (_ownsFamilyController) {
      _familyController.dispose();
    }
    if (_ownsMealPlanController) {
      _mealPlanController.dispose();
    }
    super.dispose();
  }

  NavigatorState? get _nav => _navigatorKey.currentState;

  void _routeForStatus(AuthStatus status) {
    final target = switch (status) {
      AuthStatus.onboarding => AppRoutes.onboarding,
      AuthStatus.unauthenticated || AuthStatus.initializing => AppRoutes.login,
      AuthStatus.unverified => AppRoutes.verifyEmail,
      AuthStatus.authenticated => AppRoutes.home,
    };
    _nav?.pushNamedAndRemoveUntil(target, (route) => false);
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) {
        switch (settings.name) {
          case AppRoutes.onboarding:
            return OnboardingScreen(
              controller: _authController,
              onFinished: () =>
                  _nav?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false),
            );
          case AppRoutes.login:
            return LoginScreen(
              controller: _authController,
              onLoginSuccess: _routeForStatus,
              onGoToRegister: () => _nav?.pushNamed(AppRoutes.register),
              onGoToForgotPassword: () =>
                  _nav?.pushNamed(AppRoutes.forgotPassword),
            );
          case AppRoutes.register:
            return RegisterScreen(
              controller: _authController,
              onRegistered: _routeForStatus,
              onGoToLogin: () =>
                  _nav?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false),
            );
          case AppRoutes.verifyEmail:
            return EmailVerificationScreen(
              controller: _authController,
              onVerified: () =>
                  _nav?.pushNamedAndRemoveUntil(AppRoutes.home, (_) => false),
              onSignedOut: () =>
                  _nav?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false),
            );
          case AppRoutes.forgotPassword:
            return ForgotPasswordScreen(
              controller: _authController,
              onCodeSent: (email) => _nav?.pushReplacementNamed(
                AppRoutes.resetPassword,
                arguments: email,
              ),
              onBackToLogin: () =>
                  _nav?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false),
            );
          case AppRoutes.resetPassword:
            final email = settings.arguments as String? ??
                _authController.pendingResetEmail ??
                '';
            return ResetPasswordScreen(
              controller: _authController,
              email: email,
              onResetSuccess: () =>
                  _nav?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false),
              onBackToLogin: () =>
                  _nav?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false),
            );
          case AppRoutes.home:
            return HomeShell(
              authController: _authController,
              profileController: _profileController,
              familyController: _familyController,
              mealPlanController: _mealPlanController,
              themeMode: _themeMode,
              onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
              onLoggedOut: () {
                _profileController.clearActiveUser();
                _familyController.clearActiveUser();
                _mealPlanController.clearScope();
                _nav?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
              },
            );
          case AppRoutes.splash:
          default:
            return SplashScreen(
              controller: _authController,
              splashDelay: widget.splashDelay,
              onReady: _routeForStatus,
            );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MealMatrx',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      navigatorKey: _navigatorKey,
      initialRoute: AppRoutes.splash,
      onGenerateRoute: _onGenerateRoute,
    );
  }
}
