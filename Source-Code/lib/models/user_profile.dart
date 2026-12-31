import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

enum DietaryStyle {
  vegetarian('Vegetarian'),
  vegan('Vegan'),
  eggetarian('Eggetarian'),
  nonVegetarian('Non-Vegetarian'),
  pescatarian('Pescatarian'),
  jain('Jain'),
  flexitarian('Flexitarian');

  const DietaryStyle(this.label);
  final String label;

  static DietaryStyle fromName(String? value) {
    return DietaryStyle.values.firstWhere(
      (item) => item.name == value,
      orElse: () => DietaryStyle.vegetarian,
    );
  }
}

enum SpiceLevel {
  mild('Mild'),
  medium('Medium'),
  spicy('Spicy');

  const SpiceLevel(this.label);
  final String label;

  static SpiceLevel fromName(String? value) {
    return SpiceLevel.values.firstWhere(
      (item) => item.name == value,
      orElse: () => SpiceLevel.medium,
    );
  }
}

enum GoalFocus {
  balanced('Balanced Family Health'),
  weightManagement('Weight Management'),
  highProtein('High Protein'),
  budgetSmart('Budget Smart'),
  kidFriendly('Kid-Friendly Nutrition');

  const GoalFocus(this.label);
  final String label;

  static GoalFocus fromName(String? value) {
    return GoalFocus.values.firstWhere(
      (item) => item.name == value,
      orElse: () => GoalFocus.balanced,
    );
  }
}

class AvatarPreset {
  const AvatarPreset({
    required this.id,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
  });

  final String id;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;

  static const List<AvatarPreset> defaults = [
    AvatarPreset(
      id: 'sage_chef',
      label: 'Chef',
      backgroundColor: Color(0xFFD5EFE4),
      foregroundColor: Color(0xFF1F6F54),
      icon: Icons.restaurant_rounded,
    ),
    AvatarPreset(
      id: 'saffron_pot',
      label: 'Simmer',
      backgroundColor: Color(0xFFFBE4D2),
      foregroundColor: Color(0xFFC25E1E),
      icon: Icons.soup_kitchen_rounded,
    ),
    AvatarPreset(
      id: 'olive_leaf',
      label: 'Fresh',
      backgroundColor: Color(0xFFE5F1D4),
      foregroundColor: Color(0xFF4F7A28),
      icon: Icons.eco_rounded,
    ),
    AvatarPreset(
      id: 'berry_bowl',
      label: 'Bowl',
      backgroundColor: Color(0xFFF4DFEA),
      foregroundColor: Color(0xFF8C3B67),
      icon: Icons.ramen_dining_rounded,
    ),
    AvatarPreset(
      id: 'amber_spice',
      label: 'Spice',
      backgroundColor: Color(0xFFFFF0C7),
      foregroundColor: Color(0xFFA06B00),
      icon: Icons.local_dining_rounded,
    ),
    AvatarPreset(
      id: 'ocean_home',
      label: 'Family',
      backgroundColor: Color(0xFFD9ECF5),
      foregroundColor: Color(0xFF1D6286),
      icon: Icons.family_restroom_rounded,
    ),
  ];

  static AvatarPreset? byId(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final preset in defaults) {
      if (preset.id == id) return preset;
    }
    return null;
  }
}

class NutritionGoals {
  const NutritionGoals({
    this.focus = GoalFocus.balanced,
    this.dailyCalories = 2000,
    this.proteinGrams = 75,
    this.carbsGrams = 250,
    this.fatGrams = 65,
    this.fiberGrams = 30,
    this.waterLiters = 2.5,
  });

  final GoalFocus focus;
  final int dailyCalories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final int fiberGrams;
  final double waterLiters;

  int get estimatedMacroCalories =>
      (proteinGrams * 4) + (carbsGrams * 4) + (fatGrams * 9);

  double get proteinShare =>
      estimatedMacroCalories == 0 ? 0 : (proteinGrams * 4) / estimatedMacroCalories;
  double get carbsShare =>
      estimatedMacroCalories == 0 ? 0 : (carbsGrams * 4) / estimatedMacroCalories;
  double get fatShare =>
      estimatedMacroCalories == 0 ? 0 : (fatGrams * 9) / estimatedMacroCalories;

  factory NutritionGoals.presetFor(GoalFocus focus) {
    return switch (focus) {
      GoalFocus.balanced => const NutritionGoals(
          focus: GoalFocus.balanced,
          dailyCalories: 2000,
          proteinGrams: 75,
          carbsGrams: 250,
          fatGrams: 65,
          fiberGrams: 30,
          waterLiters: 2.5,
        ),
      GoalFocus.weightManagement => const NutritionGoals(
          focus: GoalFocus.weightManagement,
          dailyCalories: 1650,
          proteinGrams: 95,
          carbsGrams: 170,
          fatGrams: 55,
          fiberGrams: 32,
          waterLiters: 3.0,
        ),
      GoalFocus.highProtein => const NutritionGoals(
          focus: GoalFocus.highProtein,
          dailyCalories: 2300,
          proteinGrams: 135,
          carbsGrams: 240,
          fatGrams: 70,
          fiberGrams: 32,
          waterLiters: 3.2,
        ),
      GoalFocus.budgetSmart => const NutritionGoals(
          focus: GoalFocus.budgetSmart,
          dailyCalories: 2050,
          proteinGrams: 70,
          carbsGrams: 270,
          fatGrams: 62,
          fiberGrams: 28,
          waterLiters: 2.5,
        ),
      GoalFocus.kidFriendly => const NutritionGoals(
          focus: GoalFocus.kidFriendly,
          dailyCalories: 1800,
          proteinGrams: 60,
          carbsGrams: 240,
          fatGrams: 60,
          fiberGrams: 24,
          waterLiters: 2.0,
        ),
    };
  }

  NutritionGoals copyWith({
    GoalFocus? focus,
    int? dailyCalories,
    int? proteinGrams,
    int? carbsGrams,
    int? fatGrams,
    int? fiberGrams,
    double? waterLiters,
  }) {
    return NutritionGoals(
      focus: focus ?? this.focus,
      dailyCalories: dailyCalories ?? this.dailyCalories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      fiberGrams: fiberGrams ?? this.fiberGrams,
      waterLiters: waterLiters ?? this.waterLiters,
    );
  }

  Map<String, dynamic> toJson() => {
        'focus': focus.name,
        'dailyCalories': dailyCalories,
        'proteinGrams': proteinGrams,
        'carbsGrams': carbsGrams,
        'fatGrams': fatGrams,
        'fiberGrams': fiberGrams,
        'waterLiters': waterLiters,
      };

  factory NutritionGoals.fromJson(Map<String, dynamic> json) {
    return NutritionGoals(
      focus: GoalFocus.fromName(json['focus'] as String?),
      dailyCalories: (json['dailyCalories'] as num?)?.round() ?? 2000,
      proteinGrams: (json['proteinGrams'] as num?)?.round() ?? 75,
      carbsGrams: (json['carbsGrams'] as num?)?.round() ?? 250,
      fatGrams: (json['fatGrams'] as num?)?.round() ?? 65,
      fiberGrams: (json['fiberGrams'] as num?)?.round() ?? 30,
      waterLiters: (json['waterLiters'] as num?)?.toDouble() ?? 2.5,
    );
  }
}

abstract final class ProfileOptions {
  static const List<String> cuisines = [
    'South Indian',
    'North Indian',
    'Traditional',
    'Mediterranean',
    'Continental',
    'Asian',
    'Mexican',
  ];

  static const List<String> allergies = [
    'Peanuts',
    'Tree Nuts',
    'Dairy',
    'Eggs',
    'Soy',
    'Wheat / Gluten',
    'Shellfish',
    'Fish',
    'Sesame',
  ];

  static const List<String> restrictions = [
    'No Onion / No Garlic',
    'Gluten-Free',
    'Lactose-Free',
    'Low Sodium',
    'Diabetic-Friendly',
    'Heart-Healthy',
    'Halal',
    'Kosher',
    'Saturday Fasting',
    'Ekadashi Fasting',
    'Navratri Fasting',
  ];

  static const List<String> genders = [
    'Prefer not to say',
    'Female',
    'Male',
    'Non-binary',
  ];

  static const List<String> currencies = ['INR', 'USD', 'EUR', 'GBP'];
}

class UserProfile {
  const UserProfile({
    required this.userId,
    required this.email,
    required this.fullName,
    this.familyName = '',
    this.phone = '',
    this.dateOfBirth,
    this.gender = 'Prefer not to say',
    this.householdSize = 4,
    this.weeklyBudget = 2500.0,
    this.currencyCode = 'INR',
    this.bio = '',
    this.photoBase64,
    this.avatarPresetId,
    this.dietaryStyle = DietaryStyle.vegetarian,
    this.cuisines = const [],
    this.spiceLevel = SpiceLevel.medium,
    this.mealFrequency = 3,
    this.dislikedIngredients = const [],
    this.allergies = const [],
    this.restrictions = const [],
    this.nutritionGoals = const NutritionGoals(),
    required this.createdAt,
    required this.updatedAt,
    this.schemaVersion = currentSchemaVersion,
  });

  static const int currentSchemaVersion = 1;

  final String userId;
  final String email;
  final String fullName;
  final String familyName;
  final String phone;
  final DateTime? dateOfBirth;
  final String gender;
  final int householdSize;
  final double weeklyBudget;
  final String currencyCode;
  final String bio;
  final String? photoBase64;
  final String? avatarPresetId;
  final DietaryStyle dietaryStyle;
  final List<String> cuisines;
  final SpiceLevel spiceLevel;
  final int mealFrequency;
  final List<String> dislikedIngredients;
  final List<String> allergies;
  final List<String> restrictions;
  final NutritionGoals nutritionGoals;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int schemaVersion;

  Uint8List? get photoBytes {
    final raw = photoBase64;
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return email.isNotEmpty ? email[0].toUpperCase() : 'M';
    }
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  int? get age {
    final dob = dateOfBirth;
    if (dob == null) return null;
    final now = DateTime.now();
    var years = now.year - dob.year;
    final hadBirthday =
        now.month > dob.month || (now.month == dob.month && now.day >= dob.day);
    if (!hadBirthday) years -= 1;
    return years < 0 ? 0 : years;
  }

  UserProfile copyWith({
    String? userId,
    String? email,
    String? fullName,
    String? familyName,
    String? phone,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? gender,
    int? householdSize,
    double? weeklyBudget,
    String? currencyCode,
    String? bio,
    String? photoBase64,
    bool clearPhoto = false,
    String? avatarPresetId,
    bool clearAvatarPreset = false,
    DietaryStyle? dietaryStyle,
    List<String>? cuisines,
    SpiceLevel? spiceLevel,
    int? mealFrequency,
    List<String>? dislikedIngredients,
    List<String>? allergies,
    List<String>? restrictions,
    NutritionGoals? nutritionGoals,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? schemaVersion,
  }) {
    return UserProfile(
      userId: userId ?? this.userId,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      familyName: familyName ?? this.familyName,
      phone: phone ?? this.phone,
      dateOfBirth: clearDateOfBirth ? null : (dateOfBirth ?? this.dateOfBirth),
      gender: gender ?? this.gender,
      householdSize: householdSize ?? this.householdSize,
      weeklyBudget: weeklyBudget ?? this.weeklyBudget,
      currencyCode: currencyCode ?? this.currencyCode,
      bio: bio ?? this.bio,
      photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
      avatarPresetId: clearAvatarPreset
          ? null
          : (avatarPresetId ?? this.avatarPresetId),
      dietaryStyle: dietaryStyle ?? this.dietaryStyle,
      cuisines: cuisines ?? this.cuisines,
      spiceLevel: spiceLevel ?? this.spiceLevel,
      mealFrequency: mealFrequency ?? this.mealFrequency,
      dislikedIngredients: dislikedIngredients ?? this.dislikedIngredients,
      allergies: allergies ?? this.allergies,
      restrictions: restrictions ?? this.restrictions,
      nutritionGoals: nutritionGoals ?? this.nutritionGoals,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      schemaVersion: schemaVersion ?? this.schemaVersion,
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'email': email,
        'fullName': fullName,
        'familyName': familyName,
        'phone': phone,
        'dateOfBirth': dateOfBirth?.toIso8601String(),
        'gender': gender,
        'householdSize': householdSize,
        'weeklyBudget': weeklyBudget,
        'currencyCode': currencyCode,
        'bio': bio,
        'photoBase64': photoBase64,
        'avatarPresetId': avatarPresetId,
        'dietaryStyle': dietaryStyle.name,
        'cuisines': cuisines,
        'spiceLevel': spiceLevel.name,
        'mealFrequency': mealFrequency,
        'dislikedIngredients': dislikedIngredients,
        'allergies': allergies,
        'restrictions': restrictions,
        'nutritionGoals': nutritionGoals.toJson(),
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'schemaVersion': schemaVersion,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final goalsRaw = json['nutritionGoals'];
    return UserProfile(
      userId: json['userId'] as String? ?? '',
      email: json['email'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      familyName: json['familyName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      dateOfBirth: json['dateOfBirth'] is String
          ? DateTime.tryParse(json['dateOfBirth'] as String)
          : null,
      gender: json['gender'] as String? ?? 'Prefer not to say',
      householdSize: (json['householdSize'] as num?)?.round() ?? 4,
      weeklyBudget: (json['weeklyBudget'] as num?)?.toDouble() ?? 2500.0,
      currencyCode: json['currencyCode'] as String? ?? 'INR',
      bio: json['bio'] as String? ?? '',
      photoBase64: json['photoBase64'] as String?,
      avatarPresetId: json['avatarPresetId'] as String?,
      dietaryStyle: DietaryStyle.fromName(json['dietaryStyle'] as String?),
      cuisines: _readStringList(json['cuisines']),
      spiceLevel: SpiceLevel.fromName(json['spiceLevel'] as String?),
      mealFrequency: (json['mealFrequency'] as num?)?.round() ?? 3,
      dislikedIngredients: _readStringList(json['dislikedIngredients']),
      allergies: _readStringList(json['allergies']),
      restrictions: _readStringList(json['restrictions']),
      nutritionGoals: goalsRaw is Map<String, dynamic>
          ? NutritionGoals.fromJson(goalsRaw)
          : const NutritionGoals(),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      schemaVersion:
          (json['schemaVersion'] as num?)?.round() ?? currentSchemaVersion,
    );
  }

  static List<String> _readStringList(Object? raw) {
    if (raw is! List) return const [];
    return raw.map((item) => item.toString()).where((s) => s.isNotEmpty).toList();
  }
}
