import 'package:material_ui/material_ui.dart';

import '../../providers/meal_plan_controller.dart';

class ShoppingScreen extends StatelessWidget {
  const ShoppingScreen({
    super.key,
    required this.mealPlanController,
    this.currencyCode = 'INR',
  });

  final MealPlanController mealPlanController;
  final String currencyCode;

  Future<void> _showAddItemDialog(BuildContext context) async {
    final result = await showDialog<
        ({String name, String category, String qty, double cost})>(
      context: context,
      builder: (_) => const _AddShoppingItemDialog(),
    );
    if (result != null) {
      await mealPlanController.addShoppingItem(
        name: result.name,
        category: result.category,
        quantity: result.qty,
        estimatedCost: result.cost,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: mealPlanController,
      builder: (context, _) {
        final data = mealPlanController.shoppingList;
        final grouped = data?.groupedByCategory ?? const {};

        return Scaffold(
          appBar: AppBar(
            title: const Text('Combined shopping list'),
            actions: [
              IconButton(
                key: const Key('shopping_add_item_button'),
                tooltip: 'Add item',
                onPressed: () => _showAddItemDialog(context),
                icon: const Icon(Icons.add_shopping_cart_rounded),
              ),
            ],
          ),
          body: data == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                  children: [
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
                                  '${data.completedItems} of ${data.totalItems} items picked',
                                  key: const Key('shopping_summary_text'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  '${(data.progress * 100).round()}%',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: colors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: data.progress,
                                minHeight: 8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Checked: $currencyCode ${data.checkedCost.toStringAsFixed(0)} of $currencyCode ${data.estimatedTotalCost.toStringAsFixed(0)} estimated',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...grouped.entries.expand((entry) => [
                          Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 6),
                            child: Text(
                              entry.key,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: colors.primary,
                                  ),
                            ),
                          ),
                          ...entry.value.map(
                            (item) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: CheckboxListTile(
                                key: Key('shopping_item_${item.id}'),
                                value: item.checked,
                                onChanged: (value) => mealPlanController
                                    .toggleShoppingItem(
                                  item.id,
                                  value ?? false,
                                ),
                                title: Text(
                                  item.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    decoration: item.checked
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                subtitle: Text(
                                  '${item.quantity} • $currencyCode ${item.estimatedCost.toStringAsFixed(0)}',
                                ),
                                secondary: IconButton(
                                  tooltip: 'Remove item',
                                  icon: const Icon(Icons.delete_outline_rounded),
                                  onPressed: () => mealPlanController
                                      .removeShoppingItem(item.id),
                                ),
                              ),
                            ),
                          ),
                        ]),
                  ],
                ),
        );
      },
    );
  }
}

class _AddShoppingItemDialog extends StatefulWidget {
  const _AddShoppingItemDialog();

  @override
  State<_AddShoppingItemDialog> createState() => _AddShoppingItemDialogState();
}

class _AddShoppingItemDialogState extends State<_AddShoppingItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1 pack');
  final _costCtrl = TextEditingController(text: '80');
  String _category = 'Produce';

  static const List<String> _categories = [
    'Produce',
    'Grains & Pulses',
    'Dairy & Protein',
    'Fasting & Pantry',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _costCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add shopping item'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('shopping_name_input'),
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Item name *'),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter an item name.' : null,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: _categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v ?? 'Produce'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _qtyCtrl,
                    decoration: const InputDecoration(labelText: 'Quantity'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    key: const Key('shopping_cost_input'),
                    controller: _costCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Cost'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('shopping_save_item_button'),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop((
                name: _nameCtrl.text,
                category: _category,
                qty: _qtyCtrl.text,
                cost: double.tryParse(_costCtrl.text.trim()) ?? 60.0,
              ));
            }
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}
