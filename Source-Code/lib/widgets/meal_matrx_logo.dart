import 'package:material_ui/material_ui.dart';

class MealMatrxLogo extends StatelessWidget {
  const MealMatrxLogo({
    super.key,
    this.size = 56,
    this.showWordmark = true,
    this.invert = false,
  });

  final double size;
  final bool showWordmark;
  final bool invert;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bg = invert ? Colors.white : colors.primary;
    final fg = invert ? colors.primary : colors.onPrimary;
    final textColor = invert ? Colors.white : colors.onSurface;
    final subColor = invert ? Colors.white70 : colors.onSurfaceVariant;

    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: invert ? 0.16 : 0.24),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(
        Icons.restaurant_menu_rounded,
        color: fg,
        size: size * 0.56,
      ),
    );

    if (!showWordmark) {
      return badge;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(height: 12),
        Text(
          'MealMatrx',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: textColor,
                letterSpacing: -0.4,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          'Weekly family meal planner',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: subColor,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }
}
