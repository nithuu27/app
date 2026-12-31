import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/meal_plan.dart';
import '../services/meal_plan_repository.dart';

class MealPlanController extends ChangeNotifier {
  MealPlanController({MealPlanRepository? repository})
      : _repository = repository ?? DatabaseMealPlanRepository() {
    _changesSub = _repository.changes.listen((_) {
      final scope = _ownerKey;
      if (scope != null) {
        loadForScope(scope, silent: true);
      }
    });
  }

  final MealPlanRepository _repository;
  StreamSubscription<int>? _changesSub;

  String? _ownerKey;
  WeeklyMealPlan? _weeklyPlan;
  ShoppingListData? _shoppingList;
  bool _isLoading = false;
  int _seed = 0;

  String? get ownerKey => _ownerKey;
  WeeklyMealPlan? get weeklyPlan => _weeklyPlan;
  ShoppingListData? get shoppingList => _shoppingList;
  bool get isLoading => _isLoading;

  void clearScope() {
    _ownerKey = null;
    _weeklyPlan = null;
    _shoppingList = null;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadForScope(String ownerKey, {bool silent = false}) async {
    _ownerKey = ownerKey;
    if (!silent) {
      _isLoading = true;
      notifyListeners();
    }
    try {
      final results = await Future.wait([
        _repository.getOrCreateWeeklyPlan(ownerKey),
        _repository.getOrCreateShoppingList(ownerKey),
      ]);
      _weeklyPlan = results[0] as WeeklyMealPlan;
      _shoppingList = results[1] as ShoppingListData;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> regenerateWeek() async {
    final scope = _ownerKey;
    if (scope == null) return;
    _seed += 1;
    _weeklyPlan = await _repository.regenerateWeeklyPlan(scope, seed: _seed);
    notifyListeners();
  }

  Future<void> toggleShoppingItem(String itemId, bool checked) async {
    final scope = _ownerKey;
    if (scope == null) return;
    _shoppingList = await _repository.toggleShoppingItem(
      ownerKey: scope,
      itemId: itemId,
      checked: checked,
    );
    notifyListeners();
  }

  Future<void> addShoppingItem({
    required String name,
    required String category,
    required String quantity,
    required double estimatedCost,
  }) async {
    final scope = _ownerKey;
    if (scope == null) return;
    final item = ShoppingItem(
      id: 'item_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      category: category,
      quantity: quantity.trim().isEmpty ? '1 unit' : quantity.trim(),
      estimatedCost: estimatedCost,
      checked: false,
    );
    _shoppingList = await _repository.addShoppingItem(
      ownerKey: scope,
      item: item,
    );
    notifyListeners();
  }

  Future<void> removeShoppingItem(String itemId) async {
    final scope = _ownerKey;
    if (scope == null) return;
    _shoppingList = await _repository.removeShoppingItem(
      ownerKey: scope,
      itemId: itemId,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _changesSub?.cancel();
    super.dispose();
  }
}
