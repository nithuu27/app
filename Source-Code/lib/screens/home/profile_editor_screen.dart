import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/user_profile.dart';
import '../../providers/profile_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/status_banner.dart';

class ProfileEditorScreen extends StatefulWidget {
  const ProfileEditorScreen({
    super.key,
    required this.controller,
    required this.initialProfile,
    required this.isCreating,
    this.imagePicker,
  });

  final ProfileController controller;
  final UserProfile initialProfile;
  final bool isCreating;
  final ImagePicker? imagePicker;

  @override
  State<ProfileEditorScreen> createState() => _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends State<ProfileEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _familyController;
  late final TextEditingController _phoneController;
  late final TextEditingController _budgetController;
  late final TextEditingController _bioController;

  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;
  late final TextEditingController _fiberController;
  late final TextEditingController _waterController;

  final TextEditingController _customAllergyController = TextEditingController();
  final TextEditingController _customRestrictionController =
      TextEditingController();
  final TextEditingController _dislikeController = TextEditingController();

  DateTime? _dateOfBirth;
  late String _gender;
  late int _householdSize;
  late String _currencyCode;
  String? _photoBase64;
  String? _avatarPresetId;
  late DietaryStyle _dietaryStyle;
  late SpiceLevel _spiceLevel;
  late int _mealFrequency;
  late GoalFocus _goalFocus;

  late Set<String> _cuisines;
  late Set<String> _allergies;
  late Set<String> _restrictions;
  late List<String> _dislikedIngredients;

  String? _photoError;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _nameController = TextEditingController(text: p.fullName);
    _familyController = TextEditingController(text: p.familyName);
    _phoneController = TextEditingController(text: p.phone);
    _budgetController = TextEditingController(
      text: p.weeklyBudget.toStringAsFixed(0),
    );
    _bioController = TextEditingController(text: p.bio);

    _caloriesController = TextEditingController(
      text: p.nutritionGoals.dailyCalories.toString(),
    );
    _proteinController = TextEditingController(
      text: p.nutritionGoals.proteinGrams.toString(),
    );
    _carbsController = TextEditingController(
      text: p.nutritionGoals.carbsGrams.toString(),
    );
    _fatController = TextEditingController(
      text: p.nutritionGoals.fatGrams.toString(),
    );
    _fiberController = TextEditingController(
      text: p.nutritionGoals.fiberGrams.toString(),
    );
    _waterController = TextEditingController(
      text: p.nutritionGoals.waterLiters.toStringAsFixed(1),
    );

    _dateOfBirth = p.dateOfBirth;
    _gender = p.gender;
    _householdSize = p.householdSize;
    _currencyCode = p.currencyCode;
    _photoBase64 = p.photoBase64;
    _avatarPresetId = p.avatarPresetId;
    _dietaryStyle = p.dietaryStyle;
    _spiceLevel = p.spiceLevel;
    _mealFrequency = p.mealFrequency;
    _goalFocus = p.nutritionGoals.focus;

    _cuisines = p.cuisines.toSet();
    _allergies = p.allergies.toSet();
    _restrictions = p.restrictions.toSet();
    _dislikedIngredients = List<String>.from(p.dislikedIngredients);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _familyController.dispose();
    _phoneController.dispose();
    _budgetController.dispose();
    _bioController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _fiberController.dispose();
    _waterController.dispose();
    _customAllergyController.dispose();
    _customRestrictionController.dispose();
    _dislikeController.dispose();
    super.dispose();
  }

  Uint8List? get _currentPhotoBytes {
    final raw = _photoBase64;
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  String get _currentInitials {
    final parts = _nameController.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return widget.initialProfile.initials;
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() => _photoError = null);
    try {
      final picker = widget.imagePicker ?? ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 500 * 1024) {
        if (!mounted) return;
        setState(() {
          _photoError = 'Please choose an image smaller than 500 KB.';
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        _photoBase64 = base64Encode(bytes);
        _avatarPresetId = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _photoError =
            'Could not open the image picker on this device. You can select a preset avatar below.';
      });
    }
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = _dateOfBirth ?? DateTime(now.year - 30, now.month, now.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (selected != null && mounted) {
      setState(() => _dateOfBirth = selected);
    }
  }

  void _applyGoalPreset(GoalFocus focus) {
    final preset = NutritionGoals.presetFor(focus);
    setState(() {
      _goalFocus = focus;
      _caloriesController.text = preset.dailyCalories.toString();
      _proteinController.text = preset.proteinGrams.toString();
      _carbsController.text = preset.carbsGrams.toString();
      _fatController.text = preset.fatGrams.toString();
      _fiberController.text = preset.fiberGrams.toString();
      _waterController.text = preset.waterLiters.toStringAsFixed(1);
    });
  }

  void _addCustomTag({
    required TextEditingController input,
    required void Function(String value) onAdd,
  }) {
    final value = input.text.trim();
    if (value.isEmpty) return;
    setState(() {
      onAdd(value);
      input.clear();
    });
  }

  NutritionGoals _parseGoals() {
    return NutritionGoals(
      focus: _goalFocus,
      dailyCalories: int.tryParse(_caloriesController.text.trim()) ?? 2000,
      proteinGrams: int.tryParse(_proteinController.text.trim()) ?? 75,
      carbsGrams: int.tryParse(_carbsController.text.trim()) ?? 250,
      fatGrams: int.tryParse(_fatController.text.trim()) ?? 65,
      fiberGrams: int.tryParse(_fiberController.text.trim()) ?? 30,
      waterLiters: double.tryParse(_waterController.text.trim()) ?? 2.5,
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fix the highlighted fields before saving.'),
        ),
      );
      return;
    }

    final draft = widget.initialProfile.copyWith(
      fullName: _nameController.text.trim(),
      familyName: _familyController.text.trim(),
      phone: _phoneController.text.trim(),
      dateOfBirth: _dateOfBirth,
      clearDateOfBirth: _dateOfBirth == null,
      gender: _gender,
      householdSize: _householdSize,
      weeklyBudget: double.tryParse(_budgetController.text.trim()) ?? 0,
      currencyCode: _currencyCode,
      bio: _bioController.text.trim(),
      photoBase64: _photoBase64,
      clearPhoto: _photoBase64 == null,
      avatarPresetId: _avatarPresetId,
      clearAvatarPreset: _avatarPresetId == null,
      dietaryStyle: _dietaryStyle,
      cuisines: _cuisines.toList()..sort(),
      spiceLevel: _spiceLevel,
      mealFrequency: _mealFrequency,
      dislikedIngredients: _dislikedIngredients,
      allergies: _allergies.toList()..sort(),
      restrictions: _restrictions.toList()..sort(),
      nutritionGoals: _parseGoals(),
    );

    final ok = await widget.controller.saveProfile(draft);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final previewGoals = _parseGoals();

    final allAllergies = <String>{
      ...ProfileOptions.allergies,
      ..._allergies,
    }.toList();
    final allRestrictions = <String>{
      ...ProfileOptions.restrictions,
      ..._restrictions,
    }.toList();

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.isCreating ? 'Create profile' : 'Edit profile',
            ),
            actions: [
              TextButton(
                key: const Key('profile_editor_save_top'),
                onPressed: ctrl.isSaving ? null : _save,
                child: const Text('Save'),
              ),
            ],
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  if (ctrl.errorMessage != null) ...[
                    StatusBanner(
                      message: ctrl.errorMessage!,
                      kind: BannerKind.error,
                    ),
                    const SizedBox(height: 12),
                  ],
                  _SectionCard(
                    title: 'Profile picture',
                    subtitle: 'Upload a photo or pick a MealMatrx avatar.',
                    icon: Icons.photo_camera_outlined,
                    child: Column(
                      children: [
                        ProfileAvatar(
                          initials: _currentInitials,
                          photoBytes: _currentPhotoBytes,
                          avatarPresetId: _avatarPresetId,
                          radius: 44,
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              key: const Key('pick_gallery_button'),
                              onPressed: ctrl.isSaving
                                  ? null
                                  : () => _pickPhoto(ImageSource.gallery),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                              ),
                              icon: const Icon(Icons.photo_library_outlined,
                                  size: 18),
                              label: const Text('Gallery'),
                            ),
                            OutlinedButton.icon(
                              key: const Key('pick_camera_button'),
                              onPressed: ctrl.isSaving
                                  ? null
                                  : () => _pickPhoto(ImageSource.camera),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                              ),
                              icon: const Icon(Icons.camera_alt_outlined,
                                  size: 18),
                              label: const Text('Camera'),
                            ),
                            if (_photoBase64 != null || _avatarPresetId != null)
                              TextButton.icon(
                                key: const Key('remove_photo_button'),
                                onPressed: () => setState(() {
                                  _photoBase64 = null;
                                  _avatarPresetId = null;
                                  _photoError = null;
                                }),
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 18),
                                label: const Text('Remove'),
                              ),
                          ],
                        ),
                        if (_photoError != null) ...[
                          const SizedBox(height: 10),
                          StatusBanner(
                            message: _photoError!,
                            kind: BannerKind.warning,
                          ),
                        ],
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Avatar presets',
                            style: textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: AvatarPreset.defaults.map((preset) {
                            final selected = _avatarPresetId == preset.id &&
                                _photoBase64 == null;
                            return InkWell(
                              key: Key('avatar_preset_${preset.id}'),
                              borderRadius: BorderRadius.circular(28),
                              onTap: () => setState(() {
                                _avatarPresetId = preset.id;
                                _photoBase64 = null;
                                _photoError = null;
                              }),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? colors.primary
                                        : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 22,
                                  backgroundColor: preset.backgroundColor,
                                  foregroundColor: preset.foregroundColor,
                                  child: Icon(preset.icon, size: 22),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Personal details',
                    subtitle: 'Tell us about you and your household.',
                    icon: Icons.person_outline_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          key: const Key('profile_full_name'),
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Full name *',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: Validators.fullName,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('profile_family_name'),
                          controller: _familyController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Family / household name',
                            prefixIcon: Icon(Icons.groups_outlined),
                          ),
                          validator: Validators.familyName,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('profile_phone'),
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone number (optional)',
                            hintText: '+91 98765 43210',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: Validators.optionalPhone,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                key: const Key('profile_dob_button'),
                                onPressed: _pickDateOfBirth,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                ),
                                icon: const Icon(Icons.cake_outlined, size: 18),
                                label: Text(
                                  _dateOfBirth == null
                                      ? 'Date of birth'
                                      : '${_dateOfBirth!.day.toString().padLeft(2, '0')}/${_dateOfBirth!.month.toString().padLeft(2, '0')}/${_dateOfBirth!.year}',
                                ),
                              ),
                            ),
                            if (_dateOfBirth != null)
                              IconButton(
                                tooltip: 'Clear date of birth',
                                onPressed: () =>
                                    setState(() => _dateOfBirth = null),
                                icon: const Icon(Icons.close_rounded),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          key: const Key('profile_gender'),
                          initialValue: _gender,
                          decoration: const InputDecoration(
                            labelText: 'Gender',
                            prefixIcon: Icon(Icons.wc_outlined),
                          ),
                          items: ProfileOptions.genders
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(item),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setState(
                            () => _gender = value ?? 'Prefer not to say',
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Household size',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Row(
                              children: [
                                IconButton.outlined(
                                  onPressed: _householdSize > 1
                                      ? () => setState(() => _householdSize--)
                                      : null,
                                  icon: const Icon(Icons.remove_rounded),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    '$_householdSize',
                                    key: const Key('profile_household_value'),
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                IconButton.outlined(
                                  key: const Key('profile_household_inc'),
                                  onPressed: _householdSize < 20
                                      ? () => setState(() => _householdSize++)
                                      : null,
                                  icon: const Icon(Icons.add_rounded),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            SizedBox(
                              width: 124,
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: _currencyCode,
                                decoration: const InputDecoration(
                                  labelText: 'Currency',
                                ),
                                items: ProfileOptions.currencies
                                    .map(
                                      (code) => DropdownMenuItem(
                                        value: code,
                                        child: Text(code),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) =>
                                    setState(() => _currencyCode = value ?? 'INR'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                key: const Key('profile_weekly_budget'),
                                controller: _budgetController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Weekly budget',
                                  prefixIcon: Icon(Icons.savings_outlined),
                                ),
                                validator: (value) =>
                                    Validators.nonNegativeAmount(
                                  value,
                                  label: 'weekly budget',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('profile_bio'),
                          controller: _bioController,
                          maxLines: 2,
                          maxLength: 240,
                          decoration: const InputDecoration(
                            labelText: 'Family cooking notes (optional)',
                            hintText: 'Prefer quick weekday lunches and fresh seasonal veg.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Dietary preferences',
                    subtitle: 'Personalize dishes, spice level, and cuisines.',
                    icon: Icons.restaurant_menu_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dietary style',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: DietaryStyle.values.map((style) {
                            return ChoiceChip(
                              key: Key('diet_${style.name}'),
                              label: Text(style.label),
                              selected: _dietaryStyle == style,
                              onSelected: (_) =>
                                  setState(() => _dietaryStyle = style),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Spice level',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<SpiceLevel>(
                          segments: SpiceLevel.values
                              .map(
                                (level) => ButtonSegment(
                                  value: level,
                                  label: Text(level.label),
                                ),
                              )
                              .toList(),
                          selected: {_spiceLevel},
                          onSelectionChanged: (selected) =>
                              setState(() => _spiceLevel = selected.first),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Meals per day: $_mealFrequency',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Slider(
                          value: _mealFrequency.toDouble(),
                          min: 2,
                          max: 6,
                          divisions: 4,
                          label: '$_mealFrequency meals',
                          onChanged: (value) =>
                              setState(() => _mealFrequency = value.round()),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Preferred cuisines',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: ProfileOptions.cuisines.map((cuisine) {
                            final selected = _cuisines.contains(cuisine);
                            return FilterChip(
                              key: Key('cuisine_$cuisine'),
                              label: Text(cuisine),
                              selected: selected,
                              onSelected: (value) => setState(() {
                                if (value) {
                                  _cuisines.add(cuisine);
                                } else {
                                  _cuisines.remove(cuisine);
                                }
                              }),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        _TagInputRow(
                          keyPrefix: 'dislike',
                          label: 'Disliked ingredients',
                          hint: 'e.g. Bitter gourd',
                          controller: _dislikeController,
                          tags: _dislikedIngredients,
                          onAdd: () => _addCustomTag(
                            input: _dislikeController,
                            onAdd: (value) {
                              if (!_dislikedIngredients.contains(value)) {
                                _dislikedIngredients.add(value);
                              }
                            },
                          ),
                          onRemove: (tag) => setState(
                            () => _dislikedIngredients.remove(tag),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Allergies',
                    subtitle: 'Meals containing these allergens will be excluded.',
                    icon: Icons.warning_amber_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: allAllergies.map((item) {
                            final selected = _allergies.contains(item);
                            return FilterChip(
                              key: Key('allergy_$item'),
                              label: Text(item),
                              selected: selected,
                              selectedColor: colors.errorContainer,
                              onSelected: (value) => setState(() {
                                if (value) {
                                  _allergies.add(item);
                                } else {
                                  _allergies.remove(item);
                                }
                              }),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        _TagInputRow(
                          keyPrefix: 'custom_allergy',
                          label: 'Add custom allergy',
                          hint: 'e.g. Mustard',
                          controller: _customAllergyController,
                          tags: const [],
                          onAdd: () => _addCustomTag(
                            input: _customAllergyController,
                            onAdd: (value) => _allergies.add(value),
                          ),
                          onRemove: (_) {},
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Restrictions & fasting',
                    subtitle: 'Health, religious, and fasting day rules.',
                    icon: Icons.celebration_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: allRestrictions.map((item) {
                            final selected = _restrictions.contains(item);
                            return FilterChip(
                              key: Key('restriction_$item'),
                              label: Text(item),
                              selected: selected,
                              onSelected: (value) => setState(() {
                                if (value) {
                                  _restrictions.add(item);
                                } else {
                                  _restrictions.remove(item);
                                }
                              }),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        _TagInputRow(
                          keyPrefix: 'custom_restriction',
                          label: 'Add custom restriction',
                          hint: 'e.g. Low purine',
                          controller: _customRestrictionController,
                          tags: const [],
                          onAdd: () => _addCustomTag(
                            input: _customRestrictionController,
                            onAdd: (value) => _restrictions.add(value),
                          ),
                          onRemove: (_) {},
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Nutrition goals',
                    subtitle: 'Daily targets per adult used to balance the menu.',
                    icon: Icons.monitor_heart_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: GoalFocus.values.map((focus) {
                            return ChoiceChip(
                              key: Key('goal_${focus.name}'),
                              label: Text(focus.label),
                              selected: _goalFocus == focus,
                              onSelected: (_) => _applyGoalPreset(focus),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                key: const Key('goal_calories'),
                                controller: _caloriesController,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  labelText: 'Calories (kcal)',
                                ),
                                validator: (v) => Validators.intRange(
                                  v,
                                  min: 1000,
                                  max: 5000,
                                  label: 'Calories',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                key: const Key('goal_water'),
                                controller: _waterController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Water (L)',
                                ),
                                validator: (v) => Validators.doubleRange(
                                  v,
                                  min: 1.0,
                                  max: 8.0,
                                  label: 'Water',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                key: const Key('goal_protein'),
                                controller: _proteinController,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  labelText: 'Protein (g)',
                                ),
                                validator: (v) => Validators.intRange(
                                  v,
                                  min: 20,
                                  max: 350,
                                  label: 'Protein',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                key: const Key('goal_carbs'),
                                controller: _carbsController,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  labelText: 'Carbs (g)',
                                ),
                                validator: (v) => Validators.intRange(
                                  v,
                                  min: 50,
                                  max: 600,
                                  label: 'Carbs',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                key: const Key('goal_fat'),
                                controller: _fatController,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  labelText: 'Fat (g)',
                                ),
                                validator: (v) => Validators.intRange(
                                  v,
                                  min: 20,
                                  max: 200,
                                  label: 'Fat',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                key: const Key('goal_fiber'),
                                controller: _fiberController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Fiber (g)',
                                ),
                                validator: (v) => Validators.intRange(
                                  v,
                                  min: 10,
                                  max: 100,
                                  label: 'Fiber',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _MacroBreakdownBar(goals: previewGoals),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    key: const Key('profile_editor_save'),
                    onPressed: ctrl.isSaving ? null : _save,
                    icon: ctrl.isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      widget.isCreating ? 'Create Profile' : 'Save Changes',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: colors.primary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _TagInputRow extends StatelessWidget {
  const _TagInputRow({
    required this.keyPrefix,
    required this.label,
    required this.hint,
    required this.controller,
    required this.tags,
    required this.onAdd,
    required this.onRemove,
  });

  final String keyPrefix;
  final String label;
  final String hint;
  final TextEditingController controller;
  final List<String> tags;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: Key('${keyPrefix}_input'),
                controller: controller,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onAdd(),
                decoration: InputDecoration(
                  labelText: label,
                  hintText: hint,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              key: Key('${keyPrefix}_add'),
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 48),
              ),
              child: const Text('Add'),
            ),
          ],
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: tags
                .map(
                  (tag) => InputChip(
                    label: Text(tag),
                    onDeleted: () => onRemove(tag),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}

class _MacroBreakdownBar extends StatelessWidget {
  const _MacroBreakdownBar({required this.goals});

  final NutritionGoals goals;

  @override
  Widget build(BuildContext context) {
    final pPct = (goals.proteinShare * 100).round();
    final cPct = (goals.carbsShare * 100).round();
    final fPct = (goals.fatShare * 100).round();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Estimated macro calories: ${goals.estimatedMacroCalories} kcal',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                Expanded(
                  flex: pPct.clamp(1, 100),
                  child: Container(height: 8, color: const Color(0xFF1F6F54)),
                ),
                Expanded(
                  flex: cPct.clamp(1, 100),
                  child: Container(height: 8, color: const Color(0xFFD97736)),
                ),
                Expanded(
                  flex: fPct.clamp(1, 100),
                  child: Container(height: 8, color: const Color(0xFF3E7CB1)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            children: [
              Text('Protein $pPct%', style: Theme.of(context).textTheme.labelSmall),
              Text('Carbs $cPct%', style: Theme.of(context).textTheme.labelSmall),
              Text('Fat $fPct%', style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}
