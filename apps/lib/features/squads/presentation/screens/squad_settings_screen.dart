import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:collection/collection.dart';
import 'package:habit_tracker/features/squads/presentation/providers/squad_provider.dart';
import 'package:habit_tracker/features/profile/presentation/providers/user_profile_provider.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/squads/presentation/widgets/change_nickname_dialog.dart';
import 'package:habit_tracker/core/utils/initial_of.dart';
import 'package:habit_tracker/core/utils/app_constants.dart';
import 'package:habit_tracker/features/squads/domain/models/squad_model.dart';
import 'package:habit_tracker/features/squads/presentation/squad_feedback.dart';

class SquadSettingsScreen extends ConsumerStatefulWidget {
  final String squadId;

  const SquadSettingsScreen({
    super.key,
    required this.squadId,
  });

  @override
  ConsumerState<SquadSettingsScreen> createState() => _SquadSettingsScreenState();
}

class _SquadSettingsScreenState extends ConsumerState<SquadSettingsScreen> {
  final TextEditingController _nameController = TextEditingController();
  int _maxMembers = 5;
  bool _requireApproval = false;
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  ActiveSquadNotifier get _squad => ref.read(activeSquadProvider.notifier);

  /// Runs a squad [action] and says how it went: [done] on success, the server's reason when it
  /// refuses. Nothing here used to wait for an action or report a failure.
  Future<bool> _run(Future<void> Function() action, {String? done}) async {
    final translations = ref.read(translationsProvider);
    try {
      await action();
      if (mounted && done != null) showSquadDone(context, done);
      return true;
    } catch (e) {
      if (mounted) showSquadError(context, translations, e);
      return false;
    }
  }

  /// Asks before an action that cannot be taken back; true when the user confirms.
  Future<bool> _confirm({required String title, required String description, required String confirm}) async {
    final translations = ref.read(translationsProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => ShadDialog.alert(
        title: Text(title),
        description: Text(description),
        actions: [
          ShadButton.outline(child: Text(translations.translate('cancel')), onPressed: () => Navigator.pop(ctx, false)),
          ShadButton.destructive(child: Text(confirm), onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    return ok == true;
  }

  /// Leaves or deletes the squad, then goes back to the squad list — the dashboard behind this
  /// screen used to switch to another squad without a word.
  Future<void> _leaveOrDelete(Future<void> Function() action, String done) async {
    final navigator = Navigator.of(context);
    if (await _run(action) && mounted) {
      navigator.popUntil((route) => route.isFirst);
      showSquadDone(navigator.context, done);
    }
  }

  static String _nameOf(SquadMemberModel m) => m.nickname ?? m.email.split('@').first;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final squad = ref.watch(activeSquadProvider).value;
    final userProfile = ref.watch(userProfileProvider).value;
    final translations = ref.watch(translationsProvider);

    if (squad == null || userProfile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final myMembership = squad.members.firstWhereOrNull((m) => m.userId == userProfile.id);
    if (myMembership == null) {
      return Scaffold(
        body: Center(child: Text(translations.translate('squad_not_member'))),
      );
    }
    final isLeader = myMembership.role == AppConstants.squadLeaderRole;

    if (!_initialized) {
      _nameController.text = squad.name;
      _maxMembers = squad.maxMembers;
      _requireApproval = squad.requireApproval;
      _initialized = true;
    }

    final approvedMembers = squad.members.where((m) => m.isApproved).toList();
    final pendingMembers = squad.members.where((m) => !m.isApproved).toList();

    return Material(
      color: Colors.transparent,
      child: Scaffold(
        appBar: AppBar(
          title: Text(translations.translate('squad_settings_title')),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // SQUAD INFO SECTION
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(translations.translate('squad_info_title'), style: theme.textTheme.large.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  if (isLeader) ...[
                    ShadInput(
                      controller: _nameController,
                      placeholder: Text(translations.translate('squad_name_placeholder')),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${translations.translate('members_limit')}: $_maxMembers',
                      style: theme.textTheme.small,
                    ),
                    Slider(
                      value: _maxMembers.toDouble(),
                      min: 2,
                      max: 10,
                      divisions: 8,
                      label: _maxMembers.toString(),
                      onChanged: (val) {
                        final currentMembers = approvedMembers.length;
                        if (val.round() >= currentMembers) {
                          setState(() => _maxMembers = val.round());
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(translations.translate('require_approval')),
                        Switch(
                          value: _requireApproval,
                          onChanged: (val) {
                            setState(() => _requireApproval = val);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ShadButton(
                      child: Text(translations.translate('squad_save_settings')),
                      onPressed: () => _run(
                        () => _squad.updateSquadSettings(widget.squadId, _nameController.text, _maxMembers, _requireApproval),
                        done: translations.translate('squad_settings_saved'),
                      ),
                    ),
                  ] else ...[
                    Text(translations.translate('squad_name_label', params: {'name': squad.name}), style: theme.textTheme.p),
                    const SizedBox(height: 8),
                    Text('${translations.translate('members_limit')}: ${squad.maxMembers}', style: theme.textTheme.p),
                    const SizedBox(height: 8),
                    Text(
                      translations.translate(squad.requireApproval ? 'squad_joining_approval' : 'squad_joining_open'),
                      style: theme.textTheme.p,
                    ),
                  ],
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(translations.translate('squad_invite_code'), style: theme.textTheme.small),
                            Text(squad.id, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.copy),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: squad.id));
                          showSquadDone(context, translations.translate('squad_code_copied'));
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // PERSONAL SQUAD SETTINGS SECTION
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(translations.translate('squad_personal_settings'), style: theme.textTheme.large.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(translations.translate('mute_chat')),
                      Switch(
                        value: myMembership.isMuted,
                        onChanged: (val) => _run(() => _squad.updateMemberSettings(
                              widget.squadId,
                              nickname: myMembership.nickname,
                              isMuted: val,
                              xpContributionEnabled: myMembership.xpContributionEnabled,
                            )),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(translations.translate('xp_contribution')),
                      Switch(
                        value: myMembership.xpContributionEnabled,
                        onChanged: (val) => _run(() => _squad.updateMemberSettings(
                              widget.squadId,
                              nickname: myMembership.nickname,
                              isMuted: myMembership.isMuted,
                              xpContributionEnabled: val,
                            )),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // PENDING REQUESTS SECTION (Leader only)
            if (isLeader && pendingMembers.isNotEmpty) ...[
              Text(
                translations.translate('pending_requests'),
                style: theme.textTheme.large.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...pendingMembers.map((m) {
                final name = _nameOf(m);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(name, style: theme.textTheme.p)),
                      ShadButton(
                        size: ShadButtonSize.sm,
                        child: Text(translations.translate('approve_btn')),
                        onPressed: () => _run(
                          () => _squad.approveMember(widget.squadId, m.userId),
                          done: translations.translate('squad_approved', params: {'name': name}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ShadButton.destructive(
                        size: ShadButtonSize.sm,
                        child: Text(translations.translate('reject_btn')),
                        onPressed: () => _run(
                          () => _squad.rejectMember(widget.squadId, m.userId),
                          done: translations.translate('squad_rejected', params: {'name': name}),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 24),
            ],

            // SQUAD MEMBERS LIST SECTION
            Text(translations.translate('squad_members_title'), style: theme.textTheme.large.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...approvedMembers.map((m) {
              final name = _nameOf(m);
              final isMe = m.userId == userProfile.id;
              
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: theme.colorScheme.primary,
                      child: Text(initialOf(name), style: TextStyle(color: theme.colorScheme.primaryForeground, fontSize: 12)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(name, style: theme.textTheme.large),
                              const SizedBox(width: 6),
                              if (m.role == AppConstants.squadLeaderRole)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    translations.translate('squad_leader_badge'),
                                    style: TextStyle(color: theme.colorScheme.primaryForeground, fontSize: 9),
                                  ),
                                ),
                            ],
                          ),
                          if (m.nickname != null)
                            Text(m.email, style: theme.textTheme.muted.copyWith(fontSize: 11)),
                        ],
                      ),
                    ),
                    
                    // Nickname edit button for everyone
                    IconButton(
                      icon: const Icon(LucideIcons.edit2, size: 16),
                      tooltip: translations.translate('squad_change_nickname'),
                      onPressed: () async {
                        final newNickname = await showDialog<String>(
                          context: context,
                          builder: (context) => ChangeNicknameDialog(
                            squadId: widget.squadId,
                            targetUserId: m.userId,
                            initialNickname: m.nickname ?? '',
                          ),
                        );
                        if (newNickname != null) {
                          await _run(() => _squad.changeMemberNickname(widget.squadId, m.userId, newNickname));
                        }
                      },
                    ),

                    // Actions menu for Leader on other members
                    if (isLeader && !isMe)
                      PopupMenuButton<String>(
                        onSelected: (value) async {
                          // Neither can be undone from here, so neither goes on one tap.
                          if (value == 'transfer') {
                            final ok = await _confirm(
                              title: translations.translate('squad_transfer_title', params: {'name': name}),
                              description: translations.translate('squad_transfer_desc'),
                              confirm: translations.translate('squad_transfer_confirm'),
                            );
                            if (ok) {
                              await _run(
                                () => _squad.changeLeader(widget.squadId, m.userId),
                                done: translations.translate('squad_transferred', params: {'name': name}),
                              );
                            }
                          } else if (value == 'kick') {
                            final ok = await _confirm(
                              title: translations.translate('squad_kick_title', params: {'name': name}),
                              description: translations.translate('squad_kick_desc'),
                              confirm: translations.translate('squad_kick_confirm'),
                            );
                            if (ok) {
                              await _run(
                                () => _squad.rejectMember(widget.squadId, m.userId),
                                done: translations.translate('squad_kicked', params: {'name': name}),
                              );
                            }
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'transfer',
                            child: Text(translations.translate('change_leader')),
                          ),
                          PopupMenuItem(
                            value: 'kick',
                            child: Text(
                              translations.translate('kick_member'),
                              style: TextStyle(color: theme.colorScheme.destructive),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 32),

            // LEAVE SQUAD BUTTON
            ShadButton.destructive(
              child: Text(translations.translate('leave_squad_btn')),
              onPressed: () async {
                final ok = await _confirm(
                  title: translations.translate('squad_leave_title'),
                  // The last member takes the squad with them; say so first.
                  description: translations.translate(
                      approvedMembers.length <= 1 ? 'squad_leave_last_desc' : 'squad_leave_desc'),
                  confirm: translations.translate('squad_leave_confirm'),
                );
                if (ok) {
                  await _leaveOrDelete(
                    () => _squad.leaveSquad(widget.squadId),
                    translations.translate('squad_left', params: {'name': squad.name}),
                  );
                }
              },
            ),
            if (isLeader) ...[
              const SizedBox(height: 16),
              ShadButton.destructive(
                child: Text(translations.translate('delete_squad_btn')),
                onPressed: () async {
                  final ok = await _confirm(
                    title: translations.translate('delete_squad_confirm_title'),
                    description: translations.translate('delete_squad_confirm_desc'),
                    confirm: translations.translate('squad_delete_confirm'),
                  );
                  if (ok) {
                    await _leaveOrDelete(
                      () => _squad.deleteSquad(widget.squadId),
                      translations.translate('squad_deleted', params: {'name': squad.name}),
                    );
                  }
                },
              ),
            ],
          ],
        ),
      ),
    ),
   );
  }
}
