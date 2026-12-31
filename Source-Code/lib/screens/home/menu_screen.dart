import 'package:material_ui/material_ui.dart';

import '../../models/auth_user.dart';
import '../../models/user_profile.dart';
import '../../widgets/profile_avatar.dart';

class _DayPlan {
  const _DayPlan(this.day, this.breakfast, this.lunch, this.dinner, this.note);

  final String day;
  final String breakfast;
  final String lunch;
  final String dinner;
  final String? note;
}

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key, required this.user, this.profile});

  final AuthUser user;
  final UserProfile? profile;

  static const List<_DayPlan> _sampleWeek = [
    _DayPlan('Mon', 'Oats & berry bowl', 'Dal khichdi & curd', 'Paneer tikka wrap', null),
    _DayPlan('Tue', 'Ragi dosa & chutney', 'Chickpea spinach curry', 'Veg pulao & raita', null),
    _DayPlan('Wed', 'Idli & sambar', 'Lemon rice & salad', 'Whole-wheat pasta', null),
    _DayPlan('Thu', 'Poha & peanuts', 'Rajma chawal', 'Grilled tofu bowl', 'High protein'),
    _DayPlan('Fri', 'Upma & fruit', 'Curd rice & pickle', 'Mushroom biryani', 'Zero repeats'),
    _DayPlan('Sat', 'Sabudana khichdi', 'Fruit & nut yogurt', 'Makhana kheer & puri', 'Fasting friendly'),
    _DayPlan('Sun', 'Paratha & curd', 'Family thali', 'Sweet corn soup', 'Festival flex'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final displayName = (profile?.fullName.trim().isNotEmpty == true)
        ? profile!.fullName.trim()
        : user.displayName.trim();
    final firstName = displayName.isNotEmpty
        ? displayName.split(RegExp(r'\s+')).first
        : 'there';
    final familyLabel = (profile?.familyName.isNotEmpty == true)
        ? profile!.familyName
        : user.familyName;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, $firstName',
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      familyLabel.isNotEmpty
                          ? '$familyLabel • 7-day balanced menu'
                          : 'Your 7-day family menu is ready',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              ProfileAvatar(
                initials: profile?.initials ?? user.initials,
                photoBytes: profile?.photoBytes,
                avatarPresetId: profile?.avatarPresetId,
                radius: 22,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.primary, colors.secondary],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'THIS WEEK AT A GLANCE',
                  style: textTheme.labelSmall?.copyWith(
                    color: Colors.white70,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '21 unique meals, zero repeats',
                  style: textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                const Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _HeroStat(icon: Icons.bolt_rounded, label: 'Balanced macros'),
                    _HeroStat(icon: Icons.savings_outlined, label: 'Budget on track'),
                    _HeroStat(icon: Icons.celebration_outlined, label: '1 fasting swap'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Weekly Menu Preview',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          ..._sampleWeek.map(
            (plan) => Card(
              margin: const EdgeInsets.only(bottom: 10),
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
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        plan.day,
                        style: TextStyle(
                          color: colors.onPrimaryContainer,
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
                            'B: ${plan.breakfast}',
                            style: textTheme.bodySmall,
                          ),
                          Text(
                            'L: ${plan.lunch}',
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'D: ${plan.dinner}',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (plan.note != null)
                      Chip(
                        label: Text(
                          plan.note!,
                          style: textTheme.labelSmall,
                        ),
                        side: BorderSide.none,
                        visualDensity: VisualDensity.compact,
                        backgroundColor: colors.secondaryContainer,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
