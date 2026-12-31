import 'package:material_ui/material_ui.dart';

import '../../models/auth_user.dart';
import '../../models/family.dart';
import '../../models/meal_plan.dart';
import '../../models/user_profile.dart';
import '../../providers/meal_plan_controller.dart';
import '../../widgets/profile_avatar.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.user,
    required this.profile,
    required this.family,
    required this.mealPlanController,
    required this.onOpenTab,
  });

  final AuthUser user;
  final UserProfile? profile;
  final FamilyGroup? family;
  final MealPlanController mealPlanController;
  final ValueChanged<int> onOpenTab;

  static const int shoppingTabIndex = 1;
  static const int familyTabIndex = 2;
  static const int eventsTabIndex = 3;
  static const int profileTabIndex = 4;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final displayName = (profile?.fullName.trim().isNotEmpty == true)
        ? profile!.fullName.trim()
        : user.displayName.trim();
    final firstName =
        displayName.isNotEmpty ? displayName.split(RegExp(r'\s+')).first : 'Chef';
    final currency = family?.currencyCode ?? profile?.currencyCode ?? 'INR';
    final budgetTarget =
        family?.weeklyBudget ?? profile?.weeklyBudget ?? 3500.0;
    final goal = profile?.nutritionGoals ?? const NutritionGoals();

    return ListenableBuilder(
      listenable: mealPlanController,
      builder: (context, _) {
        final plan = mealPlanController.weeklyPlan;
        final shopping = mealPlanController.shoppingList;
        final today = plan?.todayPlan();

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              // 1. User header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_greeting()}, $firstName',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              user.email,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            if (user.emailVerified)
                              Icon(
                                Icons.verified_rounded,
                                size: 15,
                                color: colors.primary,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    key: const Key('dashboard_profile_avatar'),
                    borderRadius: BorderRadius.circular(28),
                    onTap: () => onOpenTab(profileTabIndex),
                    child: ProfileAvatar(
                      initials: profile?.initials ?? user.initials,
                      photoBytes: profile?.photoBytes,
                      avatarPresetId: profile?.avatarPresetId,
                      radius: 24,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Hero Family & Weekly Plan overview
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colors.primary,
                      Color.lerp(colors.primary, colors.secondary, 0.55)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            family != null
                                ? '${family!.name.toUpperCase()} • ${family!.memberCount} MEMBERS'
                                : 'PERSONAL WEEKLY PLAN',
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: Colors.white70,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                            ),
                          ),
                        ),
                        if (family != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'v${family!.syncVersion} • ${family!.joinCode}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      plan != null
                          ? '${plan.uniqueDishCount} unique meals • ${plan.hasNoRepeats ? 'Zero repeats' : 'Balanced week'}'
                          : 'Preparing your balanced 7-day menu...',
                      style: textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      profile != null
                          ? '${profile!.dietaryStyle.label} • ${profile!.spiceLevel.label} spice • ${goal.focus.label}'
                          : 'Complete your profile to personalize nutrition & diet.',
                      style: textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          key: const Key('dashboard_regenerate_button'),
                          onPressed: plan == null
                              ? null
                              : () => mealPlanController.regenerateWeek(),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: colors.primary,
                            minimumSize: const Size(0, 42),
                          ),
                          icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                          label: const Text('Shuffle Week'),
                        ),
                        OutlinedButton.icon(
                          key: const Key('dashboard_open_shopping_hero'),
                          onPressed: () => onOpenTab(shoppingTabIndex),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white70),
                            minimumSize: const Size(0, 42),
                          ),
                          icon: const Icon(Icons.shopping_basket_outlined,
                              size: 18),
                          label: const Text('Shopping List'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (mealPlanController.isLoading && plan == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator()),
                ),

              // 3. Budget & Shopping Progress (live database metrics)
              if (plan != null && shopping != null) ...[
                _BudgetAndShoppingGrid(
                  currency: currency,
                  weeklyCost: plan.weeklyCost,
                  budgetTarget: budgetTarget,
                  shopping: shopping,
                  onTapShopping: () => onOpenTab(shoppingTabIndex),
                  onTapBudget: () => onOpenTab(
                    family != null ? familyTabIndex : profileTabIndex,
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 4. Today's Meals
              if (today != null) ...[
                _SectionHeader(
                  title: "Today's meals (${today.dayLabel})",
                  trailingLabel: today.specialNote ?? '${today.totalCalories} kcal',
                  onTap: () => onOpenTab(eventsTabIndex),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      for (final slot in MealSlotType.values)
                        if (today.meals[slot] != null) ...[
                          _MealTile(
                            slot: slot,
                            meal: today.meals[slot]!,
                            currency: currency,
                          ),
                          if (slot != MealSlotType.dinner)
                            const Divider(height: 1, indent: 64),
                        ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 5. Nutrition overview (real plan averages vs profile targets)
              if (plan != null) ...[
                _SectionHeader(
                  title: 'Nutrition balance',
                  trailingLabel: 'Edit goals',
                  onTap: () => onOpenTab(profileTabIndex),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Avg daily intake',
                              style: textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${plan.averageDailyCalories} / ${goal.dailyCalories} kcal',
                              style: textTheme.labelLarge?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _MetricBar(
                          label: 'Calories',
                          value: plan.averageDailyCalories.toDouble(),
                          target: goal.dailyCalories.toDouble(),
                          unit: 'kcal',
                          color: colors.primary,
                        ),
                        _MetricBar(
                          label: 'Protein',
                          value: plan.averageDailyProtein.toDouble(),
                          target: goal.proteinGrams.toDouble(),
                          unit: 'g',
                          color: const Color(0xFF1F6F54),
                        ),
                        _MetricBar(
                          label: 'Carbs',
                          value: plan.averageDailyCarbs.toDouble(),
                          target: goal.carbsGrams.toDouble(),
                          unit: 'g',
                          color: const Color(0xFFD97736),
                        ),
                        _MetricBar(
                          label: 'Fat',
                          value: plan.averageDailyFat.toDouble(),
                          target: goal.fatGrams.toDouble(),
                          unit: 'g',
                          color: const Color(0xFF3E7CB1),
                        ),
                        _MetricBar(
                          label: 'Fiber',
                          value: plan.averageDailyFiber.toDouble(),
                          target: goal.fiberGrams.toDouble(),
                          unit: 'g',
                          color: const Color(0xFF6B8E23),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 6. Family snapshot card
              _SectionHeader(
                title: 'Family & safety',
                trailingLabel: family != null ? 'Manage' : 'Set up',
                onTap: () => onOpenTab(familyTabIndex),
              ),
              const SizedBox(height: 8),
              Card(
                key: const Key('dashboard_family_card'),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => onOpenTab(familyTabIndex),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: family == null
                        ? Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: colors.secondaryContainer,
                                foregroundColor: colors.onSecondaryContainer,
                                child: const Icon(Icons.groups_outlined),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Create or join a family',
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      'Share allergies, budgets, and weekly menus.',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      family!.name,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${family!.memberCount} members',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  ...family!.members.take(4).map(
                                        (m) => Chip(
                                          visualDensity: VisualDensity.compact,
                                          side: BorderSide.none,
                                          backgroundColor:
                                              colors.surfaceContainerHighest,
                                          avatar: CircleAvatar(
                                            backgroundColor: colors.primary,
                                            foregroundColor: colors.onPrimary,
                                            child: Text(
                                              m.initials,
                                              style:
                                                  const TextStyle(fontSize: 10),
                                            ),
                                          ),
                                          label: Text(
                                            m.displayName.split(' ').first,
                                          ),
                                        ),
                                      ),
                                  if (family!.combinedAllergies.isNotEmpty)
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      side: BorderSide.none,
                                      backgroundColor: colors.errorContainer,
                                      label: Text(
                                        'Avoid: ${family!.combinedAllergies.join(', ')}',
                                      ),
                                    ),
                                  if (family!.sharedEvents.isNotEmpty)
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      side: BorderSide.none,
                                      backgroundColor:
                                          colors.secondaryContainer,
                                      label: Text(
                                        '${family!.sharedEvents.length} shared event(s)',
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 7. 7-day weekly plan preview
              if (plan != null) ...[
                _SectionHeader(
                  title: '7-day weekly plan',
                  trailingLabel: '${plan.totalMealsCount} meals',
                  onTap: () => onOpenTab(eventsTabIndex),
                ),
                const SizedBox(height: 8),
                ...plan.days.map((day) {
                  final isToday = today?.dayIndex == day.dayIndex;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: isToday
                            ? colors.primary
                            : colors.outlineVariant.withValues(alpha: 0.4),
                        width: isToday ? 1.8 : 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isToday
                                  ? colors.primary
                                  : colors.primaryContainer,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              day.dayLabel,
                              style: TextStyle(
                                color: isToday
                                    ? colors.onPrimary
                                    : colors.onPrimaryContainer,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'B: ${day.meals[MealSlotType.breakfast]?.title ?? '-'}',
                                  style: textTheme.bodySmall,
                                ),
                                Text(
                                  'L: ${day.meals[MealSlotType.lunch]?.title ?? '-'}',
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'D: ${day.meals[MealSlotType.dinner]?.title ?? '-'}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${day.totalCalories} kcal • $currency ${day.totalCost.toStringAsFixed(0)}',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (day.specialNote != null)
                            Flexible(
                              fit: FlexFit.loose,
                              child: Chip(
                                label: Text(
                                  day.specialNote!,
                                  style: textTheme.labelSmall,
                                ),
                                side: BorderSide.none,
                                visualDensity: VisualDensity.compact,
                                backgroundColor: colors.secondaryContainer,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _BudgetAndShoppingGrid extends StatelessWidget {
  const _BudgetAndShoppingGrid({
    required this.currency,
    required this.weeklyCost,
    required this.budgetTarget,
    required this.shopping,
    required this.onTapShopping,
    required this.onTapBudget,
  });

  final String currency;
  final double weeklyCost;
  final double budgetTarget;
  final ShoppingListData shopping;
  final VoidCallback onTapShopping;
  final VoidCallback onTapBudget;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final budgetRatio =
        budgetTarget <= 0 ? 0.0 : (weeklyCost / budgetTarget).clamp(0.0, 1.0);
    final overBudget = weeklyCost > budgetTarget && budgetTarget > 0;
    final remaining = budgetTarget - weeklyCost;

    final budgetCard = Card(
      key: const Key('dashboard_budget_card'),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTapBudget,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.savings_outlined,
                    size: 18,
                    color: overBudget ? colors.error : colors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Weekly budget',
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '$currency ${weeklyCost.toStringAsFixed(0)}',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'of $currency ${budgetTarget.toStringAsFixed(0)} target',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: budgetRatio,
                  minHeight: 7,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    overBudget ? colors.error : colors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                overBudget
                    ? 'Over by $currency ${remaining.abs().toStringAsFixed(0)}'
                    : '$currency ${remaining.toStringAsFixed(0)} left',
                style: textTheme.labelSmall?.copyWith(
                  color: overBudget ? colors.error : colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final shoppingCard = Card(
      key: const Key('dashboard_shopping_card'),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTapShopping,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.shopping_basket_outlined,
                    size: 18,
                    color: colors.secondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Shopping progress',
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${shopping.completedItems}/${shopping.totalItems} picked',
                key: const Key('dashboard_shopping_progress_text'),
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${(shopping.progress * 100).round()}% complete',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: shopping.progress,
                  minHeight: 7,
                  valueColor: AlwaysStoppedAnimation<Color>(colors.secondary),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$currency ${shopping.checkedCost.toStringAsFixed(0)} / ${shopping.estimatedTotalCost.toStringAsFixed(0)}',
                style: textTheme.labelSmall?.copyWith(
                  color: colors.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            children: [
              budgetCard,
              const SizedBox(height: 10),
              shoppingCard,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: budgetCard),
            const SizedBox(width: 10),
            Expanded(child: shoppingCard),
          ],
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.trailingLabel,
    required this.onTap,
  });

  final String title;
  final String trailingLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        TextButton(
          onPressed: onTap,
          child: Text(trailingLabel),
        ),
      ],
    );
  }
}

class _MealTile extends StatelessWidget {
  const _MealTile({
    required this.slot,
    required this.meal,
    required this.currency,
  });

  final MealSlotType slot;
  final MealItem meal;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final icon = switch (slot) {
      MealSlotType.breakfast => Icons.free_breakfast_outlined,
      MealSlotType.lunch => Icons.lunch_dining_outlined,
      MealSlotType.dinner => Icons.dinner_dining_outlined,
    };

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.primary,
        child: Icon(icon, size: 20),
      ),
      title: Text(
        meal.title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${slot.label} • ${meal.calories} kcal • ${meal.proteinGrams}g protein',
      ),
      trailing: Text(
        '$currency ${meal.estimatedCost.toStringAsFixed(0)}',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.primary,
            ),
      ),
    );
  }
}

class _MetricBar extends StatelessWidget {
  const _MetricBar({
    required this.label,
    required this.value,
    required this.target,
    required this.unit,
    required this.color,
  });

  final String label;
  final double value;
  final double target;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = target <= 0 ? 0.0 : (value / target).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(
                '${value.round()} / ${target.round()} $unit',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
