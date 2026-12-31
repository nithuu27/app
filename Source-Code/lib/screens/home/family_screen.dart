import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/auth_user.dart';
import '../../models/family.dart';
import '../../models/user_profile.dart';
import '../../providers/family_controller.dart';
import '../../providers/profile_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/status_banner.dart';

class FamilyScreen extends StatelessWidget {
  const FamilyScreen({
    super.key,
    required this.user,
    required this.profileController,
    required this.familyController,
  });

  final AuthUser user;
  final ProfileController profileController;
  final FamilyController familyController;

  void _copyCode(BuildContext context, String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied code $code')),
    );
  }

  Future<void> _showCreateFamilyDialog(BuildContext context) async {
    final result = await showDialog<_FamilyFormData>(
      context: context,
      builder: (_) => _FamilyFormDialog(
        title: 'Create family',
        confirmLabel: 'Create',
        initialName: profileController.profile?.familyName.isNotEmpty == true
            ? profileController.profile!.familyName
            : user.familyName,
        initialBudget: profileController.profile?.weeklyBudget ?? 3500,
        initialCurrency: profileController.profile?.currencyCode ?? 'INR',
        initialNotes: '',
        nameKey: const Key('create_family_name'),
        budgetKey: const Key('create_family_budget'),
        confirmKey: const Key('create_family_confirm'),
      ),
    );
    if (result != null) {
      await familyController.createFamily(
        user: user,
        name: result.name,
        weeklyBudget: result.budget,
        currencyCode: result.currency,
        sharedNotes: result.notes,
        userProfile: profileController.profile,
      );
    }
  }

  Future<void> _showEditFamilyDialog(
    BuildContext context,
    FamilyGroup family,
  ) async {
    final result = await showDialog<_FamilyFormData>(
      context: context,
      builder: (_) => _FamilyFormDialog(
        title: 'Edit family settings',
        confirmLabel: 'Save',
        initialName: family.name,
        initialBudget: family.weeklyBudget,
        initialCurrency: family.currencyCode,
        initialNotes: family.sharedNotes,
        nameKey: const Key('edit_family_name'),
        budgetKey: const Key('edit_family_budget'),
        confirmKey: const Key('edit_family_confirm'),
      ),
    );
    if (result != null) {
      await familyController.updateFamilySettings(
        name: result.name,
        weeklyBudget: result.budget,
        currencyCode: result.currency,
        sharedNotes: result.notes,
      );
    }
  }

  Future<void> _showInviteDialog(BuildContext context) async {
    final result = await showDialog<({String email, FamilyRole role})>(
      context: context,
      builder: (_) => const _InviteDialog(),
    );
    if (result != null) {
      await familyController.inviteMember(
        email: result.email,
        role: result.role,
      );
    }
  }

  Future<void> _showJoinByCodeDialog(BuildContext context) async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _JoinCodeDialog(),
    );
    if (code != null) {
      await familyController.joinByCode(
        user: user,
        joinCode: code,
        userProfile: profileController.profile,
      );
    }
  }

  Future<void> _showMemberPrefsDialog(
    BuildContext context,
    FamilyMember member,
  ) async {
    final updated = await showDialog<MemberPreferences>(
      context: context,
      builder: (_) => _MemberPrefsDialog(member: member),
    );
    if (updated != null) {
      await familyController.updateMemberPreferences(
        targetUserId: member.userId,
        preferences: updated,
      );
    }
  }

  Future<void> _showAddEventDialog(BuildContext context) async {
    final result =
        await showDialog<({String title, String day, bool fasting, bool festival})>(
      context: context,
      builder: (_) => const _AddEventDialog(),
    );
    if (result != null) {
      await familyController.addSharedEvent(
        title: result.title,
        dayLabel: result.day,
        isFasting: result.fasting,
        isFestival: result.festival,
      );
    }
  }

  Future<void> _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required Future<void> Function() onConfirm,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('family_confirm_dialog_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await onConfirm();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: familyController,
      builder: (context, _) {
        final family = familyController.family;
        final isAdmin = familyController.isCurrentUserAdmin;
        final incoming = familyController.incomingInvitations;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Family hub'),
            actions: [
              IconButton(
                tooltip: 'Sync now',
                onPressed: familyController.isBusy
                    ? null
                    : () => familyController.loadForUser(user),
                icon: const Icon(Icons.sync_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              if (familyController.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (familyController.errorMessage != null) ...[
                StatusBanner(
                  message: familyController.errorMessage!,
                  kind: BannerKind.error,
                ),
                const SizedBox(height: 12),
              ] else if (familyController.infoMessage != null) ...[
                StatusBanner(
                  message: familyController.infoMessage!,
                  kind: BannerKind.success,
                ),
                const SizedBox(height: 12),
              ],
              if (family == null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.groups_rounded,
                          size: 46,
                          color: colors.primary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Plan meals together',
                          textAlign: TextAlign.center,
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Create your household to share budgets, allergies, fasting days, and weekly menus—or join an existing family with a unique code.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          key: const Key('open_create_family_button'),
                          onPressed: familyController.isBusy
                              ? null
                              : () => _showCreateFamilyDialog(context),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Create Family'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          key: const Key('open_join_family_button'),
                          onPressed: familyController.isBusy
                              ? null
                              : () => _showJoinByCodeDialog(context),
                          icon: const Icon(Icons.qr_code_rounded),
                          label: const Text('Join with Code'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (incoming.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Pending invitations',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...incoming.map(
                    (inv) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              inv.familyName,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Invited by ${inv.invitedByName} as ${inv.role.label}',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton(
                                    key: Key('accept_invite_${inv.id}'),
                                    onPressed: familyController.isBusy
                                        ? null
                                        : () => familyController.acceptInvitation(
                                              user: user,
                                              invitation: inv,
                                              userProfile:
                                                  profileController.profile,
                                            ),
                                    child: const Text('Accept'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: familyController.isBusy
                                        ? null
                                        : () => familyController.declineInvitation(
                                              user: user,
                                              invitation: inv,
                                            ),
                                    child: const Text('Decline'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ] else ...[
                // Active family header.
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                family.name,
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              side: BorderSide.none,
                              backgroundColor: isAdmin
                                  ? colors.primaryContainer
                                  : colors.surfaceContainerHighest,
                              label: Text(isAdmin ? 'Admin' : 'Member'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(Icons.groups_outlined, size: 16),
                              label: Text('${family.memberCount} members'),
                            ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(Icons.savings_outlined, size: 16),
                              label: Text(
                                '${family.currencyCode} ${family.weeklyBudget.toStringAsFixed(0)}/wk',
                              ),
                            ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(Icons.sync_rounded, size: 16),
                              label: Text('Sync v${family.syncVersion}'),
                            ),
                          ],
                        ),
                        if (family.sharedNotes.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            family.sharedNotes,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const Divider(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'UNIQUE JOIN CODE',
                                    style: textTheme.labelSmall?.copyWith(
                                      letterSpacing: 0.8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    family.joinCode,
                                    key: const Key('family_join_code_text'),
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Copy joining code',
                              onPressed: () => _copyCode(context, family.joinCode),
                              icon: const Icon(Icons.copy_rounded),
                            ),
                            if (isAdmin)
                              IconButton(
                                key: const Key('regenerate_join_code_button'),
                                tooltip: 'Regenerate code',
                                onPressed: familyController.isBusy
                                    ? null
                                    : () => familyController.regenerateJoinCode(),
                                icon: const Icon(Icons.refresh_rounded),
                              ),
                          ],
                        ),
                        if (isAdmin) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.tonalIcon(
                                key: const Key('edit_family_button'),
                                onPressed: () =>
                                    _showEditFamilyDialog(context, family),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit Settings'),
                              ),
                              FilledButton.tonalIcon(
                                key: const Key('invite_member_button'),
                                onPressed: () => _showInviteDialog(context),
                                icon: const Icon(Icons.person_add_outlined,
                                    size: 18),
                                label: const Text('Invite'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Shared household data.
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
                              'Shared household data',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextButton.icon(
                              key: const Key('add_shared_event_button'),
                              onPressed: () => _showAddEventDialog(context),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Add Day'),
                            ),
                          ],
                        ),
                        Text(
                          'Avg target: ${family.averageDailyCalories} kcal/day across ${family.memberCount} member(s)',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (family.combinedAllergies.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Household allergy guard',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: family.combinedAllergies
                                .map(
                                  (a) => Chip(
                                    visualDensity: VisualDensity.compact,
                                    side: BorderSide.none,
                                    backgroundColor: colors.errorContainer,
                                    label: Text(a),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                        if (family.combinedRestrictions.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Shared restrictions',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: family.combinedRestrictions
                                .map(
                                  (r) => Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(r),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                        if (family.sharedEvents.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Festival & fasting schedule',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          ...family.sharedEvents.map(
                            (evt) => SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(evt.title),
                              subtitle: Text(
                                '${evt.dayLabel} • ${evt.isFasting ? 'Fasting' : 'Festival'}',
                              ),
                              value: evt.enabled,
                              onChanged: (val) =>
                                  familyController.toggleSharedEvent(
                                eventId: evt.id,
                                enabled: val,
                              ),
                              secondary:
                                  (isAdmin || evt.createdByUserId == user.uid)
                                      ? IconButton(
                                          tooltip: 'Remove event',
                                          icon: const Icon(
                                              Icons.delete_outline_rounded),
                                          onPressed: () => familyController
                                              .deleteSharedEvent(evt.id),
                                        )
                                      : null,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Members & individual preferences.
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Members (${family.memberCount})',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...family.members.map((member) {
                          final canEditPrefs =
                              FamilyPermissions.canEditMemberPreferences(
                            actorRole: familyController.currentRole ??
                                FamilyRole.member,
                            actorUserId: user.uid,
                            targetUserId: member.userId,
                          );
                          final canRemove = FamilyPermissions.canRemoveMember(
                            actorRole: familyController.currentRole ??
                                FamilyRole.member,
                            actorUserId: user.uid,
                            targetUserId: member.userId,
                          );
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: colors.primaryContainer,
                              foregroundColor: colors.primary,
                              child: Text(
                                member.initials,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            title: Text(
                              '${member.displayName}${member.userId == user.uid ? ' (You)' : ''}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${member.role.label} • ${member.preferences.dietaryStyle.label} • ${member.preferences.dailyCalories} kcal',
                            ),
                            trailing: PopupMenuButton<String>(
                              key: Key('member_menu_${member.userId}'),
                              onSelected: (action) async {
                                if (action == 'prefs') {
                                  await _showMemberPrefsDialog(context, member);
                                } else if (action == 'promote') {
                                  await familyController.updateMemberRole(
                                    targetUserId: member.userId,
                                    newRole: FamilyRole.admin,
                                  );
                                } else if (action == 'demote') {
                                  await familyController.updateMemberRole(
                                    targetUserId: member.userId,
                                    newRole: FamilyRole.member,
                                  );
                                } else if (action == 'remove') {
                                  await familyController
                                      .removeMember(member.userId);
                                }
                              },
                              itemBuilder: (context) => [
                                if (canEditPrefs)
                                  const PopupMenuItem(
                                    value: 'prefs',
                                    child: Text('Edit preferences'),
                                  ),
                                if (isAdmin && !member.isAdmin)
                                  const PopupMenuItem(
                                    value: 'promote',
                                    child: Text('Make Admin'),
                                  ),
                                if (isAdmin && member.isAdmin && family.adminCount > 1)
                                  const PopupMenuItem(
                                    value: 'demote',
                                    child: Text('Make Member'),
                                  ),
                                if (canRemove)
                                  const PopupMenuItem(
                                    value: 'remove',
                                    child: Text('Remove member'),
                                  ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                if (familyController.familyInvitations.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Invitations',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...familyController.familyInvitations.map(
                            (inv) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(inv.email),
                              subtitle: Text(
                                '${inv.role.label} • ${inv.status.label} • ${inv.inviteCode}',
                              ),
                              trailing: (isAdmin &&
                                      inv.status == InvitationStatus.pending)
                                  ? TextButton(
                                      onPressed: () => familyController
                                          .revokeInvitation(inv.id),
                                      child: const Text('Revoke'),
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  key: const Key('leave_family_button'),
                  onPressed: familyController.isBusy
                      ? null
                      : () => _confirmAction(
                            context,
                            title: 'Leave ${family.name}?',
                            message:
                                'You will lose access to shared household data until invited again.',
                            confirmLabel: 'Leave',
                            onConfirm: () => familyController.leaveFamily(),
                          ),
                  icon: const Icon(Icons.exit_to_app_rounded),
                  label: const Text('Leave Family'),
                ),
                if (isAdmin) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    key: const Key('delete_family_button'),
                    onPressed: familyController.isBusy
                        ? null
                        : () => _confirmAction(
                              context,
                              title: 'Delete ${family.name}?',
                              message:
                                  'This removes the family group, memberships, pending invitations, and shared events.',
                              confirmLabel: 'Delete',
                              onConfirm: () => familyController.deleteFamily(),
                            ),
                    style: TextButton.styleFrom(foregroundColor: colors.error),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Delete Family'),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _FamilyFormData {
  const _FamilyFormData({
    required this.name,
    required this.budget,
    required this.currency,
    required this.notes,
  });

  final String name;
  final double budget;
  final String currency;
  final String notes;
}

class _FamilyFormDialog extends StatefulWidget {
  const _FamilyFormDialog({
    required this.title,
    required this.confirmLabel,
    required this.initialName,
    required this.initialBudget,
    required this.initialCurrency,
    required this.initialNotes,
    required this.nameKey,
    required this.budgetKey,
    required this.confirmKey,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final double initialBudget;
  final String initialCurrency;
  final String initialNotes;
  final Key nameKey;
  final Key budgetKey;
  final Key confirmKey;

  @override
  State<_FamilyFormDialog> createState() => _FamilyFormDialogState();
}

class _FamilyFormDialogState extends State<_FamilyFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _budgetCtrl;
  late final TextEditingController _notesCtrl;
  late String _currency;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _budgetCtrl = TextEditingController(
      text: widget.initialBudget.toStringAsFixed(0),
    );
    _notesCtrl = TextEditingController(text: widget.initialNotes);
    _currency = widget.initialCurrency;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _budgetCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: widget.nameKey,
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Family name *',
                  hintText: 'The Nair Family',
                ),
                validator: (v) => (v ?? '').trim().length < 2
                    ? 'Enter at least 2 characters.'
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 108,
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _currency,
                      decoration: const InputDecoration(labelText: 'Curr.'),
                      items: ProfileOptions.currencies
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) => setState(() => _currency = v ?? 'INR'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      key: widget.budgetKey,
                      controller: _budgetCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Weekly budget',
                      ),
                      validator: (v) =>
                          Validators.nonNegativeAmount(v, label: 'budget'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Shared notes (optional)',
                  hintText: 'Weekend family dinners together.',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: widget.confirmKey,
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(
                _FamilyFormData(
                  name: _nameCtrl.text,
                  budget: double.tryParse(_budgetCtrl.text.trim()) ??
                      widget.initialBudget,
                  currency: _currency,
                  notes: _notesCtrl.text,
                ),
              );
            }
          },
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _InviteDialog extends StatefulWidget {
  const _InviteDialog();

  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  FamilyRole _role = FamilyRole.member;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Invite family member'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('invite_email_input'),
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Member email *',
                hintText: 'spouse@example.com',
              ),
              validator: Validators.email,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<FamilyRole>(
              key: const Key('invite_role_select'),
              isExpanded: true,
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: FamilyRole.values
                  .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                  .toList(),
              onChanged: (v) => setState(() => _role = v ?? FamilyRole.member),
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
          key: const Key('invite_send_button'),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop((email: _emailCtrl.text, role: _role));
            }
          },
          child: const Text('Send Invite'),
        ),
      ],
    );
  }
}

class _JoinCodeDialog extends StatefulWidget {
  const _JoinCodeDialog();

  @override
  State<_JoinCodeDialog> createState() => _JoinCodeDialogState();
}

class _JoinCodeDialogState extends State<_JoinCodeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Join a family'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('join_code_input'),
          controller: _codeCtrl,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Joining code',
            hintText: 'MM-XXXXXX',
          ),
          validator: (v) =>
              (v ?? '').trim().isEmpty ? 'Enter the joining code.' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('join_code_confirm'),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_codeCtrl.text);
            }
          },
          child: const Text('Join'),
        ),
      ],
    );
  }
}

class _MemberPrefsDialog extends StatefulWidget {
  const _MemberPrefsDialog({required this.member});

  final FamilyMember member;

  @override
  State<_MemberPrefsDialog> createState() => _MemberPrefsDialogState();
}

class _MemberPrefsDialogState extends State<_MemberPrefsDialog> {
  late DietaryStyle _style;
  late SpiceLevel _spice;
  late Set<String> _allergies;
  late Set<String> _restrictions;
  late TextEditingController _caloriesCtrl;

  @override
  void initState() {
    super.initState();
    _style = widget.member.preferences.dietaryStyle;
    _spice = widget.member.preferences.spiceLevel;
    _allergies = widget.member.preferences.allergies.toSet();
    _restrictions = widget.member.preferences.restrictions.toSet();
    _caloriesCtrl = TextEditingController(
      text: widget.member.preferences.dailyCalories.toString(),
    );
  }

  @override
  void dispose() {
    _caloriesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text("${widget.member.displayName}'s preferences"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<DietaryStyle>(
              isExpanded: true,
              initialValue: _style,
              decoration: const InputDecoration(labelText: 'Dietary style'),
              items: DietaryStyle.values
                  .map((d) => DropdownMenuItem(value: d, child: Text(d.label)))
                  .toList(),
              onChanged: (v) => setState(() => _style = v ?? _style),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<SpiceLevel>(
              isExpanded: true,
              initialValue: _spice,
              decoration: const InputDecoration(labelText: 'Spice level'),
              items: SpiceLevel.values
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                  .toList(),
              onChanged: (v) => setState(() => _spice = v ?? _spice),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('member_pref_calories'),
              controller: _caloriesCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Daily calories'),
            ),
            const SizedBox(height: 12),
            const Text('Allergies', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: ProfileOptions.allergies.map((item) {
                return FilterChip(
                  label: Text(item),
                  visualDensity: VisualDensity.compact,
                  selected: _allergies.contains(item),
                  onSelected: (val) => setState(() {
                    if (val) {
                      _allergies.add(item);
                    } else {
                      _allergies.remove(item);
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            const Text('Restrictions', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: ProfileOptions.restrictions.take(6).map((item) {
                return FilterChip(
                  label: Text(item),
                  visualDensity: VisualDensity.compact,
                  selected: _restrictions.contains(item),
                  onSelected: (val) => setState(() {
                    if (val) {
                      _restrictions.add(item);
                    } else {
                      _restrictions.remove(item);
                    }
                  }),
                );
              }).toList(),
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
          key: const Key('member_prefs_save'),
          onPressed: () {
            Navigator.of(context).pop(
              widget.member.preferences.copyWith(
                dietaryStyle: _style,
                spiceLevel: _spice,
                allergies: _allergies.toList()..sort(),
                restrictions: _restrictions.toList()..sort(),
                dailyCalories: int.tryParse(_caloriesCtrl.text.trim()) ??
                    widget.member.preferences.dailyCalories,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _AddEventDialog extends StatefulWidget {
  const _AddEventDialog();

  @override
  State<_AddEventDialog> createState() => _AddEventDialogState();
}

class _AddEventDialogState extends State<_AddEventDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  String _day = 'Sat';
  bool _isFasting = false;
  bool _isFestival = true;
  static const List<String> _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add shared day'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('shared_event_title'),
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Event title *',
                hintText: 'Diwali Feast',
              ),
              validator: (v) =>
                  (v ?? '').trim().length < 2 ? 'Enter an event title.' : null,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _day,
              decoration: const InputDecoration(labelText: 'Day'),
              items: _days
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) => setState(() => _day = v ?? 'Sat'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Fasting day'),
              value: _isFasting,
              onChanged: (v) => setState(() => _isFasting = v ?? false),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Festival day'),
              value: _isFestival,
              onChanged: (v) => setState(() => _isFestival = v ?? false),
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
          key: const Key('shared_event_save'),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop((
                title: _titleCtrl.text,
                day: _day,
                fasting: _isFasting,
                festival: _isFestival,
              ));
            }
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}
