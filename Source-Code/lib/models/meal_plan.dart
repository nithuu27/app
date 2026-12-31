enum MealSlotType {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner');

  const MealSlotType(this.label);
  final String label;

  static MealSlotType fromName(String? value) {
    return MealSlotType.values.firstWhere(
      (slot) => slot.name == value,
      orElse: () => MealSlotType.lunch,
    );
  }
}

class MealItem {
  const MealItem({
    required this.id,
    required this.title,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.fiberGrams,
    required this.estimatedCost,
    this.isFastingFriendly = false,
    this.isFestivalSpecial = false,
  });

  final String id;
  final String title;
  final int calories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final int fiberGrams;
  final double estimatedCost;
  final bool isFastingFriendly;
  final bool isFestivalSpecial;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'calories': calories,
        'proteinGrams': proteinGrams,
        'carbsGrams': carbsGrams,
        'fatGrams': fatGrams,
        'fiberGrams': fiberGrams,
        'estimatedCost': estimatedCost,
        'isFastingFriendly': isFastingFriendly,
        'isFestivalSpecial': isFestivalSpecial,
      };

  factory MealItem.fromJson(Map<String, dynamic> json) {
    return MealItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      calories: (json['calories'] as num?)?.round() ?? 450,
      proteinGrams: (json['proteinGrams'] as num?)?.round() ?? 18,
      carbsGrams: (json['carbsGrams'] as num?)?.round() ?? 55,
      fatGrams: (json['fatGrams'] as num?)?.round() ?? 14,
      fiberGrams: (json['fiberGrams'] as num?)?.round() ?? 7,
      estimatedCost: (json['estimatedCost'] as num?)?.toDouble() ?? 120.0,
      isFastingFriendly: json['isFastingFriendly'] as bool? ?? false,
      isFestivalSpecial: json['isFestivalSpecial'] as bool? ?? false,
    );
  }
}

class DayMealPlan {
  const DayMealPlan({
    required this.dayIndex,
    required this.dayLabel,
    required this.meals,
    this.specialNote,
  });

  /// 0 = Monday ... 6 = Sunday (matches `DateTime.weekday - 1`).
  final int dayIndex;
  final String dayLabel;
  final Map<MealSlotType, MealItem> meals;
  final String? specialNote;

  int get totalCalories =>
      meals.values.fold(0, (sum, item) => sum + item.calories);
  int get totalProtein =>
      meals.values.fold(0, (sum, item) => sum + item.proteinGrams);
  int get totalCarbs =>
      meals.values.fold(0, (sum, item) => sum + item.carbsGrams);
  int get totalFat => meals.values.fold(0, (sum, item) => sum + item.fatGrams);
  int get totalFiber =>
      meals.values.fold(0, (sum, item) => sum + item.fiberGrams);
  double get totalCost =>
      meals.values.fold(0.0, (sum, item) => sum + item.estimatedCost);

  Map<String, dynamic> toJson() => {
        'dayIndex': dayIndex,
        'dayLabel': dayLabel,
        'specialNote': specialNote,
        'meals': meals.map((k, v) => MapEntry(k.name, v.toJson())),
      };

  factory DayMealPlan.fromJson(Map<String, dynamic> json) {
    final mealsRaw = json['meals'] as Map<String, dynamic>? ?? const {};
    final meals = <MealSlotType, MealItem>{};
    mealsRaw.forEach((key, value) {
      if (value is Map) {
        meals[MealSlotType.fromName(key)] =
            MealItem.fromJson(Map<String, dynamic>.from(value));
      }
    });
    return DayMealPlan(
      dayIndex: (json['dayIndex'] as num?)?.round() ?? 0,
      dayLabel: json['dayLabel'] as String? ?? 'Mon',
      specialNote: json['specialNote'] as String?,
      meals: meals,
    );
  }
}

class WeeklyMealPlan {
  const WeeklyMealPlan({
    required this.id,
    required this.ownerKey,
    required this.weekLabel,
    required this.days,
    required this.updatedAt,
  });

  final String id;
  final String ownerKey;
  final String weekLabel;
  final List<DayMealPlan> days;
  final DateTime updatedAt;

  int get totalMealsCount =>
      days.fold(0, (sum, day) => sum + day.meals.length);

  int get uniqueDishCount {
    final names = <String>{};
    for (final day in days) {
      for (final meal in day.meals.values) {
        names.add(meal.title.trim().toLowerCase());
      }
    }
    return names.length;
  }

  bool get hasNoRepeats => uniqueDishCount == totalMealsCount;

  double get weeklyCost => days.fold(0.0, (sum, day) => sum + day.totalCost);

  int get averageDailyCalories => days.isEmpty
      ? 0
      : (days.fold(0, (sum, d) => sum + d.totalCalories) / days.length).round();

  int get averageDailyProtein => days.isEmpty
      ? 0
      : (days.fold(0, (sum, d) => sum + d.totalProtein) / days.length).round();

  int get averageDailyCarbs => days.isEmpty
      ? 0
      : (days.fold(0, (sum, d) => sum + d.totalCarbs) / days.length).round();

  int get averageDailyFat => days.isEmpty
      ? 0
      : (days.fold(0, (sum, d) => sum + d.totalFat) / days.length).round();

  int get averageDailyFiber => days.isEmpty
      ? 0
      : (days.fold(0, (sum, d) => sum + d.totalFiber) / days.length).round();

  DayMealPlan todayPlan({DateTime? now}) {
    final weekdayIndex = ((now ?? DateTime.now()).weekday - 1).clamp(0, 6);
    for (final day in days) {
      if (day.dayIndex == weekdayIndex) return day;
    }
    return days.first;
  }

  WeeklyMealPlan copyWith({
    String? weekLabel,
    List<DayMealPlan>? days,
    DateTime? updatedAt,
  }) {
    return WeeklyMealPlan(
      id: id,
      ownerKey: ownerKey,
      weekLabel: weekLabel ?? this.weekLabel,
      days: days ?? this.days,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerKey': ownerKey,
        'weekLabel': weekLabel,
        'days': days.map((d) => d.toJson()).toList(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory WeeklyMealPlan.fromJson(Map<String, dynamic> json) {
    final daysRaw = json['days'] as List<dynamic>? ?? const [];
    return WeeklyMealPlan(
      id: json['id'] as String? ?? '',
      ownerKey: json['ownerKey'] as String? ?? '',
      weekLabel: json['weekLabel'] as String? ?? 'This Week',
      days: daysRaw
          .map((d) => DayMealPlan.fromJson(Map<String, dynamic>.from(d as Map)))
          .toList(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
    );
  }
}

class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.estimatedCost,
    this.checked = false,
  });

  final String id;
  final String name;
  final String category;
  final String quantity;
  final double estimatedCost;
  final bool checked;

  ShoppingItem copyWith({
    String? name,
    String? category,
    String? quantity,
    double? estimatedCost,
    bool? checked,
  }) {
    return ShoppingItem(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      checked: checked ?? this.checked,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'quantity': quantity,
        'estimatedCost': estimatedCost,
        'checked': checked,
      };

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'Pantry',
      quantity: json['quantity'] as String? ?? '1 unit',
      estimatedCost: (json['estimatedCost'] as num?)?.toDouble() ?? 60.0,
      checked: json['checked'] as bool? ?? false,
    );
  }
}

class ShoppingListData {
  const ShoppingListData({
    required this.ownerKey,
    required this.items,
    required this.updatedAt,
  });

  final String ownerKey;
  final List<ShoppingItem> items;
  final DateTime updatedAt;

  int get totalItems => items.length;
  int get completedItems => items.where((item) => item.checked).length;
  double get progress => totalItems == 0 ? 0.0 : completedItems / totalItems;

  double get estimatedTotalCost =>
      items.fold(0.0, (sum, item) => sum + item.estimatedCost);

  double get checkedCost => items
      .where((item) => item.checked)
      .fold(0.0, (sum, item) => sum + item.estimatedCost);

  Map<String, List<ShoppingItem>> get groupedByCategory {
    final map = <String, List<ShoppingItem>>{};
    for (final item in items) {
      map.putIfAbsent(item.category, () => []).add(item);
    }
    return map;
  }

  ShoppingListData copyWith({
    List<ShoppingItem>? items,
    DateTime? updatedAt,
  }) {
    return ShoppingListData(
      ownerKey: ownerKey,
      items: items ?? this.items,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'ownerKey': ownerKey,
        'items': items.map((i) => i.toJson()).toList(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory ShoppingListData.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'] as List<dynamic>? ?? const [];
    return ShoppingListData(
      ownerKey: json['ownerKey'] as String? ?? '',
      items: itemsRaw
          .map(
            (item) => ShoppingItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
    );
  }
}

/// Generates balanced, zero-repeat 7-day menus and combined shopping lists.
abstract final class MealPlanGenerator {
  static WeeklyMealPlan buildDefaultWeek({
    required String ownerKey,
    int seed = 0,
    DateTime? now,
  }) {
    final ts = (now ?? DateTime.now()).toUtc();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const breakfastPool = [
      MealItem(id: 'b1', title: 'Oats & berry bowl', calories: 420, proteinGrams: 16, carbsGrams: 62, fatGrams: 11, fiberGrams: 9, estimatedCost: 95),
      MealItem(id: 'b2', title: 'Ragi dosa & chutney', calories: 390, proteinGrams: 14, carbsGrams: 58, fatGrams: 10, fiberGrams: 8, estimatedCost: 85),
      MealItem(id: 'b3', title: 'Idli & sambar', calories: 410, proteinGrams: 15, carbsGrams: 64, fatGrams: 9, fiberGrams: 7, estimatedCost: 90),
      MealItem(id: 'b4', title: 'Poha with peanuts', calories: 380, proteinGrams: 12, carbsGrams: 56, fatGrams: 12, fiberGrams: 6, estimatedCost: 75),
      MealItem(id: 'b5', title: 'Millet upma & fruit', calories: 400, proteinGrams: 13, carbsGrams: 60, fatGrams: 11, fiberGrams: 8, estimatedCost: 80),
      MealItem(id: 'b6', title: 'Sabudana khichdi', calories: 460, proteinGrams: 11, carbsGrams: 72, fatGrams: 14, fiberGrams: 5, estimatedCost: 110, isFastingFriendly: true),
      MealItem(id: 'b7', title: 'Stuffed paratha & curd', calories: 510, proteinGrams: 17, carbsGrams: 66, fatGrams: 18, fiberGrams: 7, estimatedCost: 115, isFestivalSpecial: true),
    ];
    const lunchPool = [
      MealItem(id: 'l1', title: 'Dal khichdi & curd', calories: 640, proteinGrams: 26, carbsGrams: 88, fatGrams: 18, fiberGrams: 10, estimatedCost: 145),
      MealItem(id: 'l2', title: 'Chickpea spinach curry', calories: 670, proteinGrams: 28, carbsGrams: 82, fatGrams: 20, fiberGrams: 12, estimatedCost: 160),
      MealItem(id: 'l3', title: 'Lemon rice & sprout salad', calories: 610, proteinGrams: 20, carbsGrams: 86, fatGrams: 17, fiberGrams: 9, estimatedCost: 135),
      MealItem(id: 'l4', title: 'Rajma chawal & salad', calories: 690, proteinGrams: 29, carbsGrams: 94, fatGrams: 16, fiberGrams: 13, estimatedCost: 155),
      MealItem(id: 'l5', title: 'Curd rice & roasted veg', calories: 580, proteinGrams: 19, carbsGrams: 78, fatGrams: 18, fiberGrams: 8, estimatedCost: 130),
      MealItem(id: 'l6', title: 'Fruit & nut yogurt bowl', calories: 520, proteinGrams: 18, carbsGrams: 62, fatGrams: 20, fiberGrams: 8, estimatedCost: 170, isFastingFriendly: true),
      MealItem(id: 'l7', title: 'Special festival thali', calories: 760, proteinGrams: 27, carbsGrams: 102, fatGrams: 25, fiberGrams: 11, estimatedCost: 240, isFestivalSpecial: true),
    ];
    const dinnerPool = [
      MealItem(id: 'd1', title: 'Paneer tikka wrap', calories: 620, proteinGrams: 30, carbsGrams: 58, fatGrams: 24, fiberGrams: 7, estimatedCost: 175),
      MealItem(id: 'd2', title: 'Veg pulao & mint raita', calories: 590, proteinGrams: 18, carbsGrams: 84, fatGrams: 17, fiberGrams: 8, estimatedCost: 140),
      MealItem(id: 'd3', title: 'Whole-wheat veg pasta', calories: 610, proteinGrams: 22, carbsGrams: 82, fatGrams: 18, fiberGrams: 9, estimatedCost: 165),
      MealItem(id: 'd4', title: 'Grilled tofu quinoa bowl', calories: 640, proteinGrams: 32, carbsGrams: 62, fatGrams: 22, fiberGrams: 11, estimatedCost: 195),
      MealItem(id: 'd5', title: 'Mushroom biryani', calories: 660, proteinGrams: 21, carbsGrams: 88, fatGrams: 21, fiberGrams: 9, estimatedCost: 180),
      MealItem(id: 'd6', title: 'Makhana kheer & kuttu puri', calories: 600, proteinGrams: 16, carbsGrams: 78, fatGrams: 22, fiberGrams: 7, estimatedCost: 190, isFastingFriendly: true),
      MealItem(id: 'd7', title: 'Sweet corn soup & toast', calories: 480, proteinGrams: 15, carbsGrams: 68, fatGrams: 14, fiberGrams: 8, estimatedCost: 130),
    ];

    final shift = seed % 7;
    final dayPlans = List<DayMealPlan>.generate(7, (i) {
      final b = breakfastPool[(i + shift) % 7];
      final l = lunchPool[(i + shift) % 7];
      final d = dinnerPool[(i + shift) % 7];
      String? note;
      if (b.isFastingFriendly || l.isFastingFriendly) {
        note = 'Fasting friendly';
      } else if (l.isFestivalSpecial || b.isFestivalSpecial) {
        note = 'Festival flex';
      } else if (d.proteinGrams >= 30) {
        note = 'High protein';
      }
      return DayMealPlan(
        dayIndex: i,
        dayLabel: days[i],
        specialNote: note,
        meals: {
          MealSlotType.breakfast: b,
          MealSlotType.lunch: l,
          MealSlotType.dinner: d,
        },
      );
    });

    return WeeklyMealPlan(
      id: 'plan_${ownerKey}_v$seed',
      ownerKey: ownerKey,
      weekLabel: 'This Week',
      days: dayPlans,
      updatedAt: ts,
    );
  }

  static ShoppingListData buildDefaultShoppingList({
    required String ownerKey,
    DateTime? now,
  }) {
    final ts = (now ?? DateTime.now()).toUtc();
    return ShoppingListData(
      ownerKey: ownerKey,
      updatedAt: ts,
      items: const [
        ShoppingItem(id: 's1', name: 'Spinach & mixed greens', category: 'Produce', quantity: '500 g', estimatedCost: 120, checked: true),
        ShoppingItem(id: 's2', name: 'Tomatoes & onions', category: 'Produce', quantity: '2 kg', estimatedCost: 150, checked: true),
        ShoppingItem(id: 's3', name: 'Seasonal fruits & berries', category: 'Produce', quantity: '1.5 kg', estimatedCost: 340, checked: false),
        ShoppingItem(id: 's4', name: 'Toor dal, rajma & chickpeas', category: 'Grains & Pulses', quantity: '1.5 kg', estimatedCost: 320, checked: true),
        ShoppingItem(id: 's5', name: 'Whole-wheat flour & oats', category: 'Grains & Pulses', quantity: '2 kg', estimatedCost: 260, checked: false),
        ShoppingItem(id: 's6', name: 'Paneer, tofu & fresh curd', category: 'Dairy & Protein', quantity: '900 g', estimatedCost: 390, checked: false),
        ShoppingItem(id: 's7', name: 'Sabudana & makhana', category: 'Fasting & Pantry', quantity: '400 g', estimatedCost: 220, checked: false),
        ShoppingItem(id: 's8', name: 'Cold-pressed oil & spices', category: 'Fasting & Pantry', quantity: '1 pack', estimatedCost: 290, checked: false),
      ],
    );
  }
}
