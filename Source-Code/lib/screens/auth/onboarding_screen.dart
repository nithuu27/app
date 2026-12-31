import 'package:material_ui/material_ui.dart';

import '../../providers/auth_controller.dart';
import '../../widgets/meal_matrx_logo.dart';

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.icon,
    required this.tag,
    required this.title,
    required this.description,
    required this.highlights,
  });

  final IconData icon;
  final String tag;
  final String title;
  final String description;
  final List<String> highlights;
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.controller,
    required this.onFinished,
  });

  final AuthController controller;
  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _index = 0;

  static const List<_OnboardingPageData> _pages = [
    _OnboardingPageData(
      icon: Icons.calendar_view_week_rounded,
      tag: '7-DAY MENU',
      title: 'Plan a full week in minutes',
      description:
          'Generate balanced breakfasts, lunches, and dinners tailored to every family member without repeating dishes.',
      highlights: ['Nutrition balanced', 'Member preferences', 'No repeats'],
    ),
    _OnboardingPageData(
      icon: Icons.shopping_basket_rounded,
      tag: 'SMART SHOPPING',
      title: 'One combined shopping list',
      description:
          'Merge ingredients across the entire week automatically, stay within budget, and avoid wasted groceries.',
      highlights: ['Grouped aisles', 'Budget friendly', 'Saves time'],
    ),
    _OnboardingPageData(
      icon: Icons.celebration_rounded,
      tag: 'FESTIVALS & FASTING',
      title: 'Adapts to special days',
      description:
          'Mark festival feasts or fasting days and MealMatrx reshapes the menu while keeping nutrition and cost on track.',
      highlights: ['Festival menus', 'Fasting swaps', 'Stress-free prep'],
    ),
  ];

  bool get _isLastPage => _index == _pages.length - 1;

  Future<void> _complete() async {
    await widget.controller.completeOnboarding();
    if (!mounted) return;
    widget.onFinished();
  }

  void _next() {
    if (_isLastPage) {
      _complete();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          MealMatrxLogo(size: 36, showWordmark: false),
                          SizedBox(width: 10),
                          Text(
                            'MealMatrx',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        key: const Key('onboarding_skip'),
                        onPressed: _complete,
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _pages.length,
                      onPageChanged: (value) => setState(() => _index = value),
                      itemBuilder: (context, i) {
                        final page = _pages[i];
                        return Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 112,
                                  height: 112,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        colors.primaryContainer,
                                        colors.secondaryContainer,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(32),
                                  ),
                                  child: Icon(
                                    page.icon,
                                    size: 54,
                                    color: colors.primary,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.secondaryContainer,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    page.tag,
                                    style: textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.9,
                                      color: colors.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  page.title,
                                  textAlign: TextAlign.center,
                                  style: textTheme.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  page.description,
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyLarge?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    height: 1.45,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: page.highlights
                                      .map(
                                        (item) => Chip(
                                          avatar: Icon(
                                            Icons.check_rounded,
                                            size: 16,
                                            color: colors.primary,
                                          ),
                                          label: Text(item),
                                          side: BorderSide.none,
                                          backgroundColor:
                                              colors.surfaceContainerHighest,
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (i) {
                      final active = i == _index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? colors.primary
                              : colors.outlineVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    key: const Key('onboarding_next'),
                    onPressed: _next,
                    child: Text(_isLastPage ? 'Get Started' : 'Next'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
