import 'package:material_ui/material_ui.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  final Map<String, bool> _checked = {
    'Spinach & mixed greens (500 g)': false,
    'Tomatoes & onions (2 kg)': true,
    'Toor dal & rajma (1 kg)': false,
    'Paneer & fresh curd (600 g)': false,
    'Sabudana & makhana (400 g)': false,
    'Whole-wheat flour & oats (2 kg)': true,
  };

  @override
  Widget build(BuildContext context) {
    final completed = _checked.values.where((v) => v).length;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Combined shopping list')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.shopping_bag_outlined, color: colors.primary),
              title: Text(
                '$completed of ${_checked.length} items picked',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Merged from all 7 days • Zero duplicates'),
            ),
          ),
          const SizedBox(height: 12),
          ..._checked.entries.map(
            (entry) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: CheckboxListTile(
                value: entry.value,
                onChanged: (value) =>
                    setState(() => _checked[entry.key] = value ?? false),
                title: Text(
                  entry.key,
                  style: TextStyle(
                    decoration:
                        entry.value ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
