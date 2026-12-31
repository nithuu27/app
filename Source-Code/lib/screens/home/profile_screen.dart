import 'package:material_ui/material_ui.dart';

import '../../models/user_profile.dart';
import '../../providers/auth_controller.dart';
import '../../providers/profile_controller.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/status_banner.dart';
import 'profile_editor_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.authController,
    required this.profileController,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onLoggedOut,
  });

  final AuthController authController;
  final ProfileController profileController;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onLoggedOut;

  Future<void> _openEditor(BuildContext context, {required bool isCreating}) async {
    final user = authController.user;
    if (user == null) return;
    profileController.clearMessages();
    final draft = profileController.buildDraftForUser(user);
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ProfileEditorScreen(
          controller: profileController,
          initialProfile: draft,
          isCreating: isCreating,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteProfile(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete profile record?'),
        content: const Text(
          'This removes your saved personal details, dietary preferences, allergies, restrictions, and nutrition goals from the database. Your login account stays active.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_delete_profile_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await profileController.deleteProfile();
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out of MealMatrx?'),
        content: const Text(
          'Your secure session token will be cleared on this device. Your saved profile remains stored for your next sign-in.',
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
    await authController.logout();
    profileController.clearActiveUser();
    if (!context.mounted) return;
    onLoggedOut();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final user = authController.user;

    return ListenableBuilder(
      listenable: profileController,
      builder: (context, _) {
        final profile = profileController.profile;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Profile & nutrition'),
            actions: [
              if (profile != null)
                IconButton(
                  key: const Key('profile_edit_icon_button'),
                  tooltip: 'Edit profile',
                  onPressed: () => _openEditor(context, isCreating: false),
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: [
              if (profileController.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (profileController.errorMessage != null) ...[
                StatusBanner(
                  message: profileController.errorMessage!,
                  kind: BannerKind.error,
                ),
                const SizedBox(height: 12),
              ] else if (profileController.infoMessage != null) ...[
                StatusBanner(
                  message: profileController.infoMessage!,
                  kind: BannerKind.success,
                ),
                const SizedBox(height: 12),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      ProfileAvatar(
                        initials: profile?.initials ?? user?.initials ?? 'M',
                        photoBytes: profile?.photoBytes,
                        avatarPresetId: profile?.avatarPresetId,
                        radius: 32,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile?.fullName ?? user?.displayName ?? 'Family Member',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user?.email ?? '',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            if ((profile?.familyName ?? user?.familyName ?? '').isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                profile?.familyName.isNotEmpty == true
                                    ? profile!.familyName
                                    : user!.familyName,
                                style: textTheme.labelMedium,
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
                                    authController.isCloudBackend
                                        ? Icons.cloud_done_outlined
                                        : Icons.lock_outline_rounded,
                                    size: 16,
                                    color: colors.onSurfaceVariant,
                                  ),
                                  label: Text(authController.backendName),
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
              const SizedBox(height: 14),
              if (profile == null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.assignment_ind_outlined,
                          size: 40,
                          color: colors.primary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Complete your family profile',
                          textAlign: TextAlign.center,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Add personal details, dietary preferences, allergies, fasting restrictions, and nutrition goals to personalize your weekly meal plan.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          key: const Key('create_profile_button'),
                          onPressed: () => _openEditor(context, isCreating: true),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          label: const Text('Create Profile'),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                _ProfileDetailsCard(profile: profile),
                const SizedBox(height: 12),
                _DietarySummaryCard(profile: profile),
                const SizedBox(height: 12),
                _NutritionGoalsCard(goals: profile.nutritionGoals),
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const Key('edit_profile_button'),
                  onPressed: () => _openEditor(context, isCreating: false),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Profile'),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  key: const Key('delete_profile_button'),
                  onPressed: profileController.isSaving
                      ? null
                      : () => _confirmDeleteProfile(context),
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete Profile Record'),
                ),
              ],
              const SizedBox(height: 14),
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
              const SizedBox(height: 14),
              OutlinedButton.icon(
                key: const Key('profile_logout_button'),
                onPressed: authController.isBusy
                    ? null
                    : () => _confirmLogout(context),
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
      },
    );
  }
}

class _ProfileDetailsCard extends StatelessWidget {
  const _ProfileDetailsCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Personal & household',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _InfoPill(
                  icon: Icons.groups_outlined,
                  label: '${profile.householdSize} members',
                ),
                _InfoPill(
                  icon: Icons.savings_outlined,
                  label:
                      '${profile.currencyCode} ${profile.weeklyBudget.toStringAsFixed(0)}/week',
                ),
                if (profile.age != null)
                  _InfoPill(
                    icon: Icons.cake_outlined,
                    label: '${profile.age} yrs',
                  ),
                if (profile.phone.isNotEmpty)
                  _InfoPill(
                    icon: Icons.phone_outlined,
                    label: profile.phone,
                  ),
                _InfoPill(
                  icon: Icons.wc_outlined,
                  label: profile.gender,
                ),
              ],
            ),
            if (profile.bio.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                profile.bio,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DietarySummaryCard extends StatelessWidget {
  const _DietarySummaryCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dietary, allergies & restrictions',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  visualDensity: VisualDensity.compact,
                  side: BorderSide.none,
                  label: Text(profile.dietaryStyle.label),
                  backgroundColor: colors.primaryContainer,
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  side: BorderSide.none,
                  label: Text('${profile.spiceLevel.label} spice'),
                  backgroundColor: colors.secondaryContainer,
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  side: BorderSide.none,
                  label: Text('${profile.mealFrequency} meals/day'),
                ),
              ],
            ),
            if (profile.cuisines.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Cuisines', style: textTheme.labelMedium),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: profile.cuisines
                    .map((item) => Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(item),
                        ))
                    .toList(),
              ),
            ],
            if (profile.allergies.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Allergies', style: textTheme.labelMedium),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: profile.allergies
                    .map((item) => Chip(
                          visualDensity: VisualDensity.compact,
                          side: BorderSide.none,
                          backgroundColor: colors.errorContainer,
                          label: Text(item),
                        ))
                    .toList(),
              ),
            ],
            if (profile.restrictions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Restrictions & fasting', style: textTheme.labelMedium),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: profile.restrictions
                    .map((item) => Chip(
                          visualDensity: VisualDensity.compact,
                          side: BorderSide.none,
                          backgroundColor: colors.surfaceContainerHighest,
                          label: Text(item),
                        ))
                    .toList(),
              ),
            ],
            if (profile.dislikedIngredients.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Avoided ingredients', style: textTheme.labelMedium),
              const SizedBox(height: 4),
              Text(
                profile.dislikedIngredients.join(', '),
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NutritionGoalsCard extends StatelessWidget {
  const _NutritionGoalsCard({required this.goals});

  final NutritionGoals goals;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Nutrition goals',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Flexible(
                  child: Text(
                    goals.focus.label,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _InfoPill(
                  icon: Icons.local_fire_department_outlined,
                  label: '${goals.dailyCalories} kcal/day',
                ),
                _InfoPill(
                  icon: Icons.fitness_center_outlined,
                  label: '${goals.proteinGrams}g protein',
                ),
                _InfoPill(
                  icon: Icons.grain_outlined,
                  label: '${goals.carbsGrams}g carbs',
                ),
                _InfoPill(
                  icon: Icons.opacity_outlined,
                  label: '${goals.fatGrams}g fat',
                ),
                _InfoPill(
                  icon: Icons.eco_outlined,
                  label: '${goals.fiberGrams}g fiber',
                ),
                _InfoPill(
                  icon: Icons.water_drop_outlined,
                  label: '${goals.waterLiters.toStringAsFixed(1)}L water',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: colors.primary),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
