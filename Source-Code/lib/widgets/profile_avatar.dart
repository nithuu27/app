import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/user_profile.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    this.photoBytes,
    this.avatarPresetId,
    this.radius = 28,
  });

  final String initials;
  final Uint8List? photoBytes;
  final String? avatarPresetId;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (photoBytes != null && photoBytes!.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: colors.primaryContainer,
        backgroundImage: MemoryImage(photoBytes!),
      );
    }

    final preset = AvatarPreset.byId(avatarPresetId);
    if (preset != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: preset.backgroundColor,
        foregroundColor: preset.foregroundColor,
        child: Icon(preset.icon, size: radius * 0.96),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.primary,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: radius * 0.64,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
