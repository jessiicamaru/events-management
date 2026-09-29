import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_calendar_style.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_sessions_provider.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/widgets/squad_event_sheet.dart';

/// Opens a squad session's details as a bottom sheet.
Future<void> showSquadSessionSheet(BuildContext context, SquadSession session) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SquadSessionSheet(session: session),
    );

/// One squad session: when it is, who has done it, and the caller's own part — plus edit and
/// delete for its creator and the squad's leader.
class SquadSessionSheet extends ConsumerStatefulWidget {
  const SquadSessionSheet({super.key, required this.session});

  final SquadSession session;

  @override
  ConsumerState<SquadSessionSheet> createState() => _SquadSessionSheetState();
}

class _SquadSessionSheetState extends ConsumerState<SquadSessionSheet> {
  bool _busy = false;

  SquadSession get _s => widget.session;

  /// Runs [action], then closes the sheet with [message]; a failure keeps it open and says so.
  Future<void> _run(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final translations = ref.read(translationsProvider);
    final toaster = ShadToaster.maybeOf(context);
    try {
      final message = await action();
      if (!mounted) return;
      Navigator.of(context).pop();
      if (message != null) toaster?.show(ShadToast(description: Text(message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      toaster?.show(ShadToast.destructive(description: Text(translations.translate('squad_action_failed'))));
    }
  }

  Future<void> _delete() async {
    final translations = ref.read(translationsProvider);
    final onlyThisDay = await showDialog<bool>(
      context: context,
      builder: (context) => ShadDialog.alert(
        title: Text(translations.translate('squad_session_delete_title')),
        description: Text(translations.translate('squad_session_delete_desc')),
        // Stacked: two long labels side by side do not fit a phone.
        actionsAxis: Axis.vertical,
        actions: [
          if (_s.repeats)
            ShadButton.outline(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(translations.translate('squad_session_delete_this_day')),
            ),
          ShadButton.destructive(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(translations.translate(_s.repeats ? 'squad_session_delete_all' : 'squad_session_delete')),
          ),
        ],
      ),
    );
    if (onlyThisDay == null) return;
    await _run(() async {
      await ref.read(squadCalendarActionsProvider).delete(_s, onlyThisDay: onlyThisDay);
      return null;
    });
  }

  Future<void> _edit() async {
    // This sheet's own context goes with it; the navigator's stays to open the form from.
    final navigator = Navigator.of(context);
    navigator.pop();
    await showSquadEventSheet(navigator.context, squadId: _s.squadId, squadName: _s.squadName, editing: _s);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final translations = ref.watch(translationsProvider);
    final locale = ref.watch(localeProvider);
    final color = SquadCalendarStyle.colorOf(_s.squadId);
    final started = _s.hasStarted(clock.now());
    final actions = ref.read(squadCalendarActionsProvider);

    Widget line(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Icon(icon, size: 16, color: theme.colorScheme.mutedForeground),
              const SizedBox(width: 8),
              Expanded(child: Text(text, style: theme.textTheme.small)),
            ],
          ),
        );

    final repeatText = switch (SquadEventRepeat.of(_s.recurrenceRule)) {
      SquadEventRepeat.none => null,
      SquadEventRepeat.daily => translations.translate('squad_session_repeats_daily'),
      SquadEventRepeat.weekly => translations.translate('squad_session_repeats_weekly',
          params: {'days': SquadCalendarStyle.weekdays(locale, SquadEventDraft.weekdaysOf(_s.recurrenceRule))}),
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SquadBadge(squadId: _s.squadId, name: _s.squadName),
            const SizedBox(height: 10),
            Text(_s.title, style: theme.textTheme.h4),
            line(LucideIcons.clock,
                SquadCalendarStyle.when(locale, _s, nextDayLabel: translations.translate('event_ends_next_day'))),
            if (repeatText != null) line(LucideIcons.repeat, repeatText),
            if (_s.createdByName != null)
              line(LucideIcons.userPen, translations.translate('squad_session_created_by', params: {'name': _s.createdByName!})),
            const SizedBox(height: 16),
            Text(
              translations.translate('squad_session_done_count',
                  params: {'done': '${_s.doneBy.length}', 'total': '${_s.memberCount}'}),
              style: theme.textTheme.small.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            _s.doneBy.isEmpty
                ? Text(translations.translate('squad_session_nobody_done'), style: theme.textTheme.muted)
                : Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final member in _s.doneBy)
                        ShadBadge.secondary(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.check, size: 12, color: color),
                              const SizedBox(width: 4),
                              Text(member.name),
                            ],
                          ),
                        ),
                    ],
                  ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: _s.checkedIn
                  ? ShadButton.outline(
                      onPressed: _busy ? null : () => _run(() async {
                            await actions.undoCheckIn(_s);
                            return null;
                          }),
                      leading: const Icon(LucideIcons.undo2, size: 16),
                      child: Text(translations.translate('squad_session_undo_done')),
                    )
                  : ShadButton(
                      onPressed: _busy || !started
                          ? null
                          : () => _run(() async {
                                final xp = await actions.checkIn(_s);
                                return translations.translate('squad_session_xp', params: {'xp': '$xp'});
                              }),
                      leading: const Icon(LucideIcons.circleCheck, size: 16),
                      child: Text(translations.translate(started ? 'squad_session_mark_done' : 'squad_session_not_yet')),
                    ),
            ),
            if (_s.canManage) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ShadButton.ghost(
                      onPressed: _busy ? null : _edit,
                      leading: const Icon(LucideIcons.pencil, size: 16),
                      child: Text(translations.translate('squad_session_edit')),
                    ),
                  ),
                  Expanded(
                    child: ShadButton.ghost(
                      onPressed: _busy ? null : _delete,
                      leading: Icon(LucideIcons.trash2, size: 16, color: theme.colorScheme.destructive),
                      child: Text(
                        translations.translate('squad_session_delete'),
                        style: TextStyle(color: theme.colorScheme.destructive),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
