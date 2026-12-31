import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal_plan.dart';

abstract class MealPlanRepository {
  Stream<int> get changes;

  Future<WeeklyMealPlan> getOrCreateWeeklyPlan(String ownerKey);
  Future<WeeklyMealPlan> saveWeeklyPlan(WeeklyMealPlan plan);
  Future<WeeklyMealPlan> regenerateWeeklyPlan(String ownerKey, {int seed = 1});

  Future<ShoppingListData> getOrCreateShoppingList(String ownerKey);
  Future<ShoppingListData> saveShoppingList(ShoppingListData list);
  Future<ShoppingListData> toggleShoppingItem({
    required String ownerKey,
    required String itemId,
    required bool checked,
  });
  Future<ShoppingListData> addShoppingItem({
    required String ownerKey,
    required ShoppingItem item,
  });
  Future<ShoppingListData> removeShoppingItem({
    required String ownerKey,
    required String itemId,
  });
}

abstract class _BaseMealPlanRepository implements MealPlanRepository {
  _BaseMealPlanRepository({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final StreamController<int> _changesController =
      StreamController<int>.broadcast();
  int _rev = 0;

  @override
  Stream<int> get changes => _changesController.stream;

  void _emit() {
    _rev += 1;
    if (!_changesController.isClosed) {
      _changesController.add(_rev);
    }
  }

  DateTime _nowUtc() => _clock().toUtc();

  Future<Map<String, Map<String, dynamic>>> readPlans();
  Future<void> writePlans(Map<String, Map<String, dynamic>> table);
  Future<Map<String, Map<String, dynamic>>> readShopping();
  Future<void> writeShopping(Map<String, Map<String, dynamic>> table);

  @override
  Future<WeeklyMealPlan> getOrCreateWeeklyPlan(String ownerKey) async {
    final table = await readPlans();
    final existing = table[ownerKey];
    if (existing != null) {
      return WeeklyMealPlan.fromJson(existing);
    }
    final generated = MealPlanGenerator.buildDefaultWeek(
      ownerKey: ownerKey,
      now: _nowUtc(),
    );
    table[ownerKey] = generated.toJson();
    await writePlans(table);
    return generated;
  }

  @override
  Future<WeeklyMealPlan> saveWeeklyPlan(WeeklyMealPlan plan) async {
    final table = await readPlans();
    final updated = plan.copyWith(updatedAt: _nowUtc());
    table[updated.ownerKey] = updated.toJson();
    await writePlans(table);
    _emit();
    return updated;
  }

  @override
  Future<WeeklyMealPlan> regenerateWeeklyPlan(
    String ownerKey, {
    int seed = 1,
  }) async {
    final generated = MealPlanGenerator.buildDefaultWeek(
      ownerKey: ownerKey,
      seed: seed,
      now: _nowUtc(),
    );
    return saveWeeklyPlan(generated);
  }

  @override
  Future<ShoppingListData> getOrCreateShoppingList(String ownerKey) async {
    final table = await readShopping();
    final existing = table[ownerKey];
    if (existing != null) {
      return ShoppingListData.fromJson(existing);
    }
    final generated = MealPlanGenerator.buildDefaultShoppingList(
      ownerKey: ownerKey,
      now: _nowUtc(),
    );
    table[ownerKey] = generated.toJson();
    await writeShopping(table);
    return generated;
  }

  @override
  Future<ShoppingListData> saveShoppingList(ShoppingListData list) async {
    final table = await readShopping();
    final updated = list.copyWith(updatedAt: _nowUtc());
    table[updated.ownerKey] = updated.toJson();
    await writeShopping(table);
    _emit();
    return updated;
  }

  @override
  Future<ShoppingListData> toggleShoppingItem({
    required String ownerKey,
    required String itemId,
    required bool checked,
  }) async {
    final current = await getOrCreateShoppingList(ownerKey);
    final items = current.items.map((item) {
      if (item.id != itemId) return item;
      return item.copyWith(checked: checked);
    }).toList();
    return saveShoppingList(current.copyWith(items: items));
  }

  @override
  Future<ShoppingListData> addShoppingItem({
    required String ownerKey,
    required ShoppingItem item,
  }) async {
    final current = await getOrCreateShoppingList(ownerKey);
    return saveShoppingList(current.copyWith(items: [...current.items, item]));
  }

  @override
  Future<ShoppingListData> removeShoppingItem({
    required String ownerKey,
    required String itemId,
  }) async {
    final current = await getOrCreateShoppingList(ownerKey);
    final items = current.items.where((item) => item.id != itemId).toList();
    return saveShoppingList(current.copyWith(items: items));
  }
}

class DatabaseMealPlanRepository extends _BaseMealPlanRepository {
  DatabaseMealPlanRepository({
    this._preferences,
    super.clock,
  });

  static const String plansTableKey = 'mealmatrx.db.weekly_plans.v1';
  static const String shoppingTableKey = 'mealmatrx.db.shopping_lists.v1';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<Map<String, Map<String, dynamic>>> _readTable(String key) async {
    final prefs = await _prefs();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return {};
    return decoded.map(
      (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)),
    );
  }

  Future<void> _writeTable(
    String key,
    Map<String, Map<String, dynamic>> table,
  ) async {
    final prefs = await _prefs();
    await prefs.setString(key, jsonEncode(table));
  }

  @override
  Future<Map<String, Map<String, dynamic>>> readPlans() =>
      _readTable(plansTableKey);

  @override
  Future<void> writePlans(Map<String, Map<String, dynamic>> table) =>
      _writeTable(plansTableKey, table);

  @override
  Future<Map<String, Map<String, dynamic>>> readShopping() =>
      _readTable(shoppingTableKey);

  @override
  Future<void> writeShopping(Map<String, Map<String, dynamic>> table) =>
      _writeTable(shoppingTableKey, table);
}

class InMemoryMealPlanRepository extends _BaseMealPlanRepository {
  InMemoryMealPlanRepository({super.clock});

  final Map<String, Map<String, dynamic>> _plans = {};
  final Map<String, Map<String, dynamic>> _shopping = {};

  @override
  Future<Map<String, Map<String, dynamic>>> readPlans() async =>
      _plans.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v)));

  @override
  Future<void> writePlans(Map<String, Map<String, dynamic>> table) async {
    _plans
      ..clear()
      ..addAll(table);
  }

  @override
  Future<Map<String, Map<String, dynamic>>> readShopping() async =>
      _shopping.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v)));

  @override
  Future<void> writeShopping(Map<String, Map<String, dynamic>> table) async {
    _shopping
      ..clear()
      ..addAll(table);
  }
}
