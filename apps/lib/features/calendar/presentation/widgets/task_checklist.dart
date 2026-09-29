import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';

/// One row of a [TaskChecklist]: what an event's details show of a task.
class TaskChecklistItem {
  const TaskChecklistItem({
    required this.id,
    required this.title,
    required this.done,
    this.description,
    this.estimatedMinutes,
    this.trailing,
  });

  final String id;
  final String title;
  final bool done;
  final String? description;
  final int? estimatedMinutes;

  /// Anything more the row shows at its end, such as how many of a squad have done it.
  final Widget? trailing;
}

/// An event's tasks in its details panel — a heading, then a box holding a progress bar and a
/// checkbox per task. Personal events and squad sessions both show theirs in it.
class TaskChecklist extends ConsumerWidget {
  const TaskChecklist({super.key, required this.body});

  /// What the box holds: usually a [TaskChecklistBody], or a spinner while it loads.
  final Widget body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final translations = ref.watch(translationsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(translations.translate('tasks_checklist'), style: theme.textTheme.small.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(border: Border.all(color: theme.colorScheme.border), borderRadius: theme.radius),
          child: body,
        ),
      ],
    );
  }
}

/// The tasks themselves: the share done, then each with its checkbox. [onChanged] null
/// leaves every checkbox disabled.
class TaskChecklistBody extends ConsumerWidget {
  const TaskChecklistBody({super.key, required this.items, required this.onChanged});

  final List<TaskChecklistItem> items;
  final void Function(TaskChecklistItem item, bool done)? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final translations = ref.watch(translationsProvider);

    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(child: Text(translations.translate('no_tasks_for_event'), style: theme.textTheme.muted)),
      );
    }

    final doneCount = items.where((t) => t.done).length;
    final progress = doneCount / items.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: theme.colorScheme.secondary,
                    color: progress == 1.0 ? Colors.green : theme.colorScheme.primary,
                    minHeight: 8,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text('$doneCount/${items.length}', style: theme.textTheme.small.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const Divider(height: 1),
        for (var i = 0; i < items.length; i++)
          Container(
            decoration: BoxDecoration(
              border: i < items.length - 1 ? Border(bottom: BorderSide(color: theme.colorScheme.border)) : null,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
              child: ShadCheckbox(
                value: items[i].done,
                onChanged: onChanged == null ? null : (done) => onChanged!(items[i], done),
                label: _TaskLabel(item: items[i]),
              ),
            ),
          ),
      ],
    );
  }
}

class _TaskLabel extends StatelessWidget {
  const _TaskLabel({required this.item});

  final TaskChecklistItem item;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: TextStyle(
                  decoration: item.done ? TextDecoration.lineThrough : null,
                  color: item.done ? theme.colorScheme.mutedForeground : null,
                ),
              ),
              if (item.description != null)
                Text(
                  item.description!,
                  style: theme.textTheme.small.copyWith(color: theme.colorScheme.mutedForeground, fontSize: 11),
                ),
            ],
          ),
        ),
        if (item.estimatedMinutes != null)
          ShadBadge.secondary(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.clock, size: 10),
                const SizedBox(width: 4),
                Text('${item.estimatedMinutes}m'),
              ],
            ),
          ),
        if (item.trailing != null) ...[const SizedBox(width: 6), item.trailing!],
      ],
    );
  }
}
