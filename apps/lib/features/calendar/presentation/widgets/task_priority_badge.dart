import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_task_model.dart';

/// A task's difficulty as a small coloured tag: green, orange or red.
class TaskPriorityBadge extends ConsumerWidget {
  const TaskPriorityBadge({super.key, required this.priority});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final translations = ref.watch(translationsProvider);
    final (color, key) = switch (priority) {
      TaskPriority.high => (Colors.red, 'priority_high'),
      TaskPriority.medium => (Colors.orange, 'priority_medium'),
      TaskPriority.low => (Colors.green, 'priority_low'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        translations.translate(key),
        style: theme.textTheme.small.copyWith(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
