import 'package:material_ui/material_ui.dart';

import '../../providers/auth_controller.dart';
import '../../providers/family_controller.dart';
import '../../providers/profile_controller.dart';
import 'events_screen.dart';
import 'family_screen.dart';
import 'menu_screen.dart';
import 'profile_screen.dart';
import 'shopping_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.authController,
    required this.profileController,
    required this.familyController,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onLoggedOut,
  });

  final AuthController authController;
  final ProfileController profileController;
  final FamilyController familyController;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onLoggedOut;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    final user = widget.authController.user;
    if (user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.profileController.loadForUser(user.uid, force: true);
        widget.familyController.loadForUser(user);
      });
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
      ]),
      builder: (context, _) {
        final destinations = <Widget>[
          MenuScreen(user: user, profile: widget.profileController.profile),
          const ShoppingScreen(),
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
                icon: Icon(Icons.restaurant_menu_outlined),
                selectedIcon: Icon(Icons.restaurant_menu_rounded),
                label: 'Menu',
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
