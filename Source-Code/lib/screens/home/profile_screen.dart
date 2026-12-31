import 'package:material_ui/material_ui.dart';

import '../../providers/auth_controller.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.controller,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onLoggedOut,
  });

  final AuthController controller;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onLoggedOut;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out of MealMatrx?'),
        content: const Text(
          'Your secure session token will be cleared on this device. You can sign back in anytime.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_logout_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await controller.logout();
    if (!context.mounted) return;
    onLoggedOut();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final user = controller.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Account & preferences')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.primary,
                    child: Text(
                      user?.initials ?? 'M',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'Family Member',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                        ),
                        if (user?.familyName.isNotEmpty == true) ...[
                          const SizedBox(height: 2),
                          Text(
                            user!.familyName,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Chip(
                              visualDensity: VisualDensity.compact,
                              side: BorderSide.none,
                              avatar: Icon(
                                user?.emailVerified == true
                                    ? Icons.verified_rounded
                                    : Icons.pending_outlined,
                                size: 16,
                                color: colors.primary,
                              ),
                              label: Text(
                                user?.emailVerified == true
                                    ? 'Email verified'
                                    : 'Unverified',
                              ),
                              backgroundColor: colors.primaryContainer,
                            ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              side: BorderSide.none,
                              avatar: Icon(
                                controller.isCloudBackend
                                    ? Icons.cloud_done_outlined
                                    : Icons.lock_outline_rounded,
                                size: 16,
                                color: colors.onSurfaceVariant,
                              ),
                              label: Text(controller.backendName),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('Appearance'),
                  subtitle: Text(switch (themeMode) {
                    ThemeMode.light => 'Light theme',
                    ThemeMode.dark => 'Dark theme',
                    ThemeMode.system => 'Match system',
                  }),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.brightness_auto_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (selection) =>
                        onThemeModeChanged(selection.first),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('profile_logout_button'),
            onPressed: controller.isBusy ? null : () => _confirmLogout(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.error,
              side: BorderSide(color: colors.error.withValues(alpha: 0.6)),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
