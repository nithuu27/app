import 'package:material_ui/material_ui.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final Set<String> _enabled = {'Saturday Fasting'};

  static const List<(String, String, IconData)> _events = [
    ('Saturday Fasting', 'Swap grains for sabudana, fruits & makhana', Icons.spa_outlined),
    ('Festival Feast', 'Add celebratory sweets & special family thali', Icons.celebration_outlined),
    ('No-Onion / No-Garlic', 'Adjust sauces and curries automatically', Icons.eco_outlined),
    ('Vegetarian Day', 'Keep all 3 meals plant-forward', Icons.local_florist_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Festival & fasting days')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            'Toggle special days and MealMatrx adapts your weekly plan and shopping list automatically.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          ..._events.map(
            (event) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: SwitchListTile(
                secondary: Icon(event.$3, color: colors.primary),
                title: Text(
                  event.$1,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(event.$2),
                value: _enabled.contains(event.$1),
                onChanged: (value) => setState(() {
                  if (value) {
                    _enabled.add(event.$1);
                  } else {
                    _enabled.remove(event.$1);
                  }
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
