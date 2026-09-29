import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/core/utils/time_range_format.dart';
import 'package:habit_tracker/core/widgets/details_sheet.dart';
import 'package:habit_tracker/features/calendar/presentation/providers/event_category_provider.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/task_checklist.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_calendar_style.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_sessions_provider.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/widgets/squad_event_sheet.dart';

/// Opens a squad session's details in the same sliding panel as a personal event's.
Future<void> showSquadSessionSheet(BuildContext context, SquadSession session) =>
    showDetailsSheet<void>(context, SquadSessionSheet(session: session));

/// One squad session, laid out as a personal event's details are (`EventDetailsSheet`):
/// date, time, how it repeats, category, who made it, and who has done it; then the
/// caller's own part, edit and delete for the squad's leader, and close.
class SquadSessionSheet extends ConsumerStatefulWidget {
  const SquadSessionSheet({super.key, required this.session});

  final SquadSession session;

  @override
  ConsumerState<SquadSessionSheet> createState() => _SquadSessionSheetState();
}

class _SquadSessionSheetState extends ConsumerState<SquadSessionSheet> {
  bool _busy = false;

  /// The tasks as this panel shows them: ticking one updates it here at once, since the
  /// session it was opened with does not change under it.
  late List<SquadSessionTask> _tasks = widget.session.tasks;

  SquadSession get _s => widget.session;

  /// A stand-in for the caller in a task's "done by" count, until the calendar reloads.
  static const SquadSessionMember _me = SquadSessionMember(userId: '', name: '');

  /// A tick on its way to the server; the checkboxes wait for it, so two cannot cross.
  bool _ticking = false;

  Future<void> _setTaskDone(SquadSessionTask task, bool done) async {
    final translations = ref.read(translationsProvider);
    final toaster = ShadToaster.maybeOf(context);
    setState(() => _ticking = true);
    try {
      await ref.read(squadCalendarActionsProvider).setTaskDone(_s, task, done: done);
      if (!mounted) return;
      setState(() {
        _tasks = [
          for (final t in _tasks)
            t.id != task.id ? t : t.withDone(done, done ? [...t.doneBy, _me] : (t.doneBy.toList()..removeLast())),
        ];
      });
    } catch (_) {
      toaster?.show(ShadToast.destructive(description: Text(translations.translate('squad_action_failed'))));
    } finally {
      if (mounted) setState(() => _ticking = false);
    }
  }

  /// Runs [action], then closes the panel with [message]; a failure keeps it open and says so.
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
    // This panel's own context goes with it; the navigator's stays to open the form from.
    final navigator = Navigator.of(context);
    navigator.pop();
    await showSquadEventSheet(navigator.context, squadId: _s.squadId, squadName: _s.squadName, editing: _s);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final translations = ref.watch(translationsProvider);
    final locale = ref.watch(localeProvider);
    final localeStr = locale == AppLocale.en ? 'en_US' : 'vi';
    final started = _s.hasStarted(clock.now());
    final actions = ref.read(squadCalendarActionsProvider);
    final color = SquadCalendarStyle.colorOf(_s.squadId);

    final categories = _s.categoryId == null
        ? const []
        : ref.watch(eventCategoriesProvider(squadId: _s.squadId)).value ?? const [];
    final category = categories.where((c) => c.id == _s.categoryId).firstOrNull;

    final repeatText = switch (SquadEventRepeat.of(_s.recurrenceRule)) {
      SquadEventRepeat.none => null,
      SquadEventRepeat.daily => translations.translate('squad_session_repeats_daily'),
      SquadEventRepeat.weekly => translations.translate('squad_session_repeats_weekly',
          params: {'days': SquadCalendarStyle.weekdays(locale, SquadEventDraft.weekdaysOf(_s.recurrenceRule))}),
    };

    return DetailsSheet(
      title: _s.title,
      subtitle: Align(alignment: Alignment.centerLeft, child: SquadBadge(squadId: _s.squadId, name: _s.squadName)),
      children: [
        DetailRow(
          icon: LucideIcons.calendar,
          label: translations.translate('date'),
          value: DateFormat('EEEE, MMM d, yyyy', localeStr).format(_s.occurrenceDate),
        ),
        DetailRow(
          icon: LucideIcons.clock,
          label: translations.translate('time'),
          value: formatTimeRange(_s.startTime, _s.endTime, nextDayLabel: translations.translate('event_ends_next_day')),
        ),
        if (repeatText != null)
          DetailRow(icon: LucideIcons.repeat, label: translations.translate('repeat'), value: repeatText),
        if (category != null)
          DetailRow(icon: LucideIcons.tag, label: translations.translate('category'), value: category.name),
        if (_s.createdByName != null)
          DetailRow(
            icon: LucideIcons.userPen,
            label: translations.translate('squad_session_creator'),
            value: _s.createdByName!,
          ),
        DetailRow(
          icon: LucideIcons.checkCircle,
          label: translations.translate('status'),
          value: translations.translate('squad_session_done_count',
              params: {'done': '${_s.doneBy.length}', 'total': '${_s.memberCount}'}),
        ),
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
        if (_tasks.isNotEmpty) ...[
          const SizedBox(height: 4),
          // The personal panel's checklist; the box counts the caller's own ticks, and each
          // row how many of the squad have done that task.
          TaskChecklist(
            body: TaskChecklistBody(
              items: [
                for (final task in _tasks)
                  TaskChecklistItem(
                    id: task.id,
                    title: task.title,
                    done: task.done,
                    description: task.description,
                    estimatedMinutes: task.estimatedMinutes,
                    trailing: _SquadTaskCount(done: task.doneBy.length, of: _s.memberCount),
                  ),
              ],
              // Any session, the coming ones too, as a personal event's tasks: a tick grants
              // nothing, so there is nothing to wait for — unlike marking the session done.
              onChanged: _ticking ? null : (item, done) => _setTaskDone(_tasks.firstWhere((t) => t.id == item.id), done),
            ),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: _s.checkedIn
              ? ShadButton.outline(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                            await actions.undoCheckIn(_s);
                            return null;
                          }),
                  leading: const Icon(LucideIcons.undo2, size: 16),
                  child: Text(translations.translate('squad_session_undo_done')),
                )
              : ShadButton(
                  backgroundColor: Colors.green,
                  hoverBackgroundColor: Colors.green.withValues(alpha: 0.9),
                  onPressed: _busy || !started || !_s.checkInOpen
                      ? null
                      : () => _run(() async {
                            final xp = await actions.checkIn(_s);
                            return translations.translate('squad_session_xp', params: {'xp': '$xp'});
                          }),
                  leading: const Icon(LucideIcons.circleCheck, size: 16),
                  child: Text(translations.translate(switch ((started, _s.checkInOpen)) {
                    (false, _) => 'squad_session_not_yet',
                    (true, false) => 'squad_session_closed',
                    (true, true) => 'squad_session_mark_done',
                  })),
                ),
        ),
        if (_s.canManage) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ShadButton.outline(
                  onPressed: _busy ? null : _edit,
                  leading: const Icon(LucideIcons.pencil, size: 16),
                  child: Text(translations.translate('squad_session_edit')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ShadButton.destructive(
                  onPressed: _busy ? null : _delete,
                  leading: const Icon(LucideIcons.trash2, size: 16),
                  child: Text(translations.translate('squad_session_delete')),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: ShadButton.ghost(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(translations.translate('close')),
          ),
        ),
      ],
    );
  }
}

/// How many of the squad have done a task at this session, as "1/3".
class _SquadTaskCount extends StatelessWidget {
  const _SquadTaskCount({required this.done, required this.of});

  final int done;
  final int of;

  @override
  Widget build(BuildContext context) => ShadBadge.outline(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.users, size: 10),
            const SizedBox(width: 4),
            Text('$done/$of'),
          ],
        ),
      );
}
