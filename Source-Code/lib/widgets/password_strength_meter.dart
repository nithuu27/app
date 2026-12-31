import 'package:material_ui/material_ui.dart';

import '../utils/validators.dart';

class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({
    super.key,
    required this.password,
  });

  final String password;

  @override
  Widget build(BuildContext context) {
    final strength = Validators.checkPasswordStrength(password);
    final colors = Theme.of(context).colorScheme;

    final Color barColor;
    if (strength.metCount <= 2) {
      barColor = colors.error;
    } else if (strength.metCount <= 4) {
      barColor = const Color(0xFFD97736);
    } else {
      barColor = colors.primary;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: password.isEmpty ? 0 : strength.score,
                  minHeight: 6,
                  backgroundColor: colors.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              password.isEmpty ? 'Strength' : strength.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: password.isEmpty ? colors.onSurfaceVariant : barColor,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            _RuleChip(label: '8+ chars', met: strength.hasMinLength),
            _RuleChip(label: 'Uppercase', met: strength.hasUppercase),
            _RuleChip(label: 'Lowercase', met: strength.hasLowercase),
            _RuleChip(label: 'Number', met: strength.hasDigit),
            _RuleChip(label: 'Symbol', met: strength.hasSpecialChar),
          ],
        ),
      ],
    );
  }
}

class _RuleChip extends StatelessWidget {
  const _RuleChip({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fg = met ? colors.primary : colors.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.circle_outlined,
          size: 14,
          color: fg,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: met ? FontWeight.w600 : FontWeight.w400,
              ),
        ),
      ],
    );
  }
}
