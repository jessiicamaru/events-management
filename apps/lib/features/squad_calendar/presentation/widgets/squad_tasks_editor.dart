import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/task_form_dialog.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/task_priority_badge.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';

/// A squad event's tasks in its form, as the personal form's task list (`EventTasksEditor`):
/// a heading with "Add task", then the list in a bordered box, each task with its estimate,
/// difficulty, edit and delete, dragged to reorder; added and edited in the same dialog
/// (`TaskFormDialog`). No checkbox here: each member ticks a squad task for themselves, at
/// each session.
class SquadTasksEditor extends ConsumerWidget {
  const SquadTasksEditor({super.key, required this.tasks, required this.onChanged, this.enabled = true});

  final List<SquadTaskDraft> tasks;
  final ValueChanged<List<SquadTaskDraft>> onChanged;
  final bool enabled;

  /// Asks for a task, starting from [current] when editing one; null when the user cancels.
  /// An edited task keeps its id, which keeps who ticked it.
  Future<SquadTaskDraft?> _ask(BuildContext context, {SquadTaskDraft? current}) async {
    final value = await showTaskFormDialog(
      context,
      initial: current == null
          ? null
          : TaskFormValue(
              title: current.title,
              description: current.description,
              priority: current.priority,
              estimatedMinutes: current.estimatedMinutes,
            ),
    );
    if (value == null) return null;
    return SquadTaskDraft(
      id: current?.id,
      title: value.title,
      description: value.description,
      priority: value.priority,
      estimatedMinutes: value.estimatedMinutes,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final t = ref.watch(translationsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(t.translate('event_tasks_title'), style: theme.textTheme.small.copyWith(fontWeight: FontWeight.w600)),
            ShadButton.ghost(
              size: ShadButtonSize.sm,
              onPressed: !enabled
                  ? null
                  : () async {
                      final task = await _ask(context);
                      if (task != null) onChanged([...tasks, task]);
                    },
              child: Row(
                children: [
                  const Icon(LucideIcons.plus, size: 16),
                  const SizedBox(width: 4),
                  Text(t.translate('add_task')),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(border: Border.all(color: theme.colorScheme.border), borderRadius: theme.radius),
          child: tasks.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(t.translate('no_tasks_yet'), style: theme.textTheme.muted, textAlign: TextAlign.center),
                )
              : ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: enabled,
                  itemCount: tasks.length,
                  onReorder: (from, to) {
                    final reordered = [...tasks];
                    final moved = reordered.removeAt(from);
                    reordered.insert(from < to ? to - 1 : to, moved);
                    onChanged(reordered);
                  },
                  itemBuilder: (context, i) {
                    final task = tasks[i];
                    return Container(
                      // The draft itself, not its id: a new task has none yet.
                      key: ObjectKey(task),
                      decoration: BoxDecoration(
                        border: i < tasks.length - 1 ? Border(bottom: BorderSide(color: theme.colorScheme.border)) : null,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          children: [
                            const Icon(LucideIcons.gripVertical, size: 16, color: Colors.grey),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(task.title, style: theme.textTheme.small.copyWith(fontWeight: FontWeight.w500)),
                                  if (task.estimatedMinutes != null)
                                    Text('${task.estimatedMinutes} ${t.translate('minutes_short')}',
                                        style: theme.textTheme.muted),
                                ],
                              ),
                            ),
                            TaskPriorityBadge(priority: task.priority),
                            ShadButton.ghost(
                              size: ShadButtonSize.sm,
                              onPressed: !enabled
                                  ? null
                                  : () async {
                                      final edited = await _ask(context, current: task);
                                      if (edited != null) onChanged([...tasks]..[i] = edited);
                                    },
                              child: const Icon(LucideIcons.pencil, size: 16),
                            ),
                            ShadButton.ghost(
                              size: ShadButtonSize.sm,
                              onPressed: !enabled ? null : () => onChanged([...tasks]..removeAt(i)),
                              child: const Icon(LucideIcons.trash, size: 16, color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
