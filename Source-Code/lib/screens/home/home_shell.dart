import 'package:material_ui/material_ui.dart';

import '../../providers/auth_controller.dart';
import '../../providers/family_controller.dart';
import '../../providers/meal_plan_controller.dart';
import '../../providers/profile_controller.dart';
import 'dashboard_screen.dart';
import 'events_screen.dart';
import 'family_screen.dart';
import 'profile_screen.dart';
import 'shopping_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.authController,
    required this.profileController,
    required this.familyController,
    required this.mealPlanController,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onLoggedOut,
  });

  final AuthController authController;
  final ProfileController profileController;
  final FamilyController familyController;
  final MealPlanController mealPlanController;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onLoggedOut;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  String? _loadedMealScope;

  @override
  void initState() {
    super.initState();
    widget.familyController.addListener(_syncMealScope);
    final user = widget.authController.user;
    if (user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await Future.wait([
          widget.profileController.loadForUser(user.uid, force: true),
          widget.familyController.loadForUser(user),
        ]);
        if (mounted) _syncMealScope();
      });
    }
  }

  @override
  void dispose() {
    widget.familyController.removeListener(_syncMealScope);
    super.dispose();
  }

  void _syncMealScope() {
    final user = widget.authController.user;
    if (user == null) return;
    final scope = widget.familyController.family?.id ?? user.uid;
    if (_loadedMealScope != scope) {
      _loadedMealScope = scope;
      widget.mealPlanController.loadForScope(scope);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authController.user;
    if (user == null) {
      return const SizedBox.shrink();
    }

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.profileController,
        widget.familyController,
        widget.mealPlanController,
      ]),
      builder: (context, _) {
        final currency = widget.familyController.family?.currencyCode ??
            widget.profileController.profile?.currencyCode ??
            'INR';

        final destinations = <Widget>[
          DashboardScreen(
            user: user,
            profile: widget.profileController.profile,
            family: widget.familyController.family,
            mealPlanController: widget.mealPlanController,
            onOpenTab: (index) => setState(() => _selectedIndex = index),
          ),
          ShoppingScreen(
            mealPlanController: widget.mealPlanController,
            currencyCode: currency,
          ),
          FamilyScreen(
            user: user,
            profileController: widget.profileController,
            familyController: widget.familyController,
          ),
          const EventsScreen(),
          ProfileScreen(
            authController: widget.authController,
            profileController: widget.profileController,
            themeMode: widget.themeMode,
            onThemeModeChanged: widget.onThemeModeChanged,
            onLoggedOut: widget.onLoggedOut,
          ),
        ];

        return Scaffold(
          body: IndexedStack(index: _selectedIndex, children: destinations),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard_rounded),
                label: 'Dashboard',
              ),
              NavigationDestination(
                icon: Icon(Icons.shopping_basket_outlined),
                selectedIcon: Icon(Icons.shopping_basket_rounded),
                label: 'Shopping',
              ),
              NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups_rounded),
                label: 'Family',
              ),
              NavigationDestination(
                icon: Icon(Icons.celebration_outlined),
                selectedIcon: Icon(Icons.celebration_rounded),
                label: 'Events',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}
