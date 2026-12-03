import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_task_model.dart';

/// What a task's form asks for: the same for a personal event's task and a squad event's.
class TaskFormValue {
  const TaskFormValue({required this.title, this.description, this.priority = TaskPriority.medium, this.estimatedMinutes});

  final String title;
  final String? description;
  final TaskPriority priority;
  final int? estimatedMinutes;
}

/// Asks for a task's title, description, difficulty and estimate, starting from [initial]
/// when editing one. Null when the user cancels.
Future<TaskFormValue?> showTaskFormDialog(BuildContext context, {TaskFormValue? initial}) =>
    showDialog<TaskFormValue>(context: context, builder: (_) => TaskFormDialog(initial: initial));

/// A task's form. Owns its text fields' controllers, which must outlive the dialog's
/// closing animation.
class TaskFormDialog extends ConsumerStatefulWidget {
  const TaskFormDialog({super.key, this.initial});

  final TaskFormValue? initial;

  @override
  ConsumerState<TaskFormDialog> createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends ConsumerState<TaskFormDialog> {
  late final TextEditingController _title = TextEditingController(text: widget.initial?.title);
  late final TextEditingController _description = TextEditingController(text: widget.initial?.description);
  late final TextEditingController _estimate =
      TextEditingController(text: widget.initial?.estimatedMinutes?.toString());
  late TaskPriority _priority = widget.initial?.priority ?? TaskPriority.medium;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _estimate.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    // A task needs a title; the dialog stays open until it has one.
    if (title.isEmpty) return;
    final description = _description.text.trim();
    Navigator.of(context).pop(TaskFormValue(
      title: title,
      description: description.isEmpty ? null : description,
      priority: _priority,
      estimatedMinutes: int.tryParse(_estimate.text.trim()),
    ));
  }

  String _label(AppTranslations t, TaskPriority priority) => t.translate(switch (priority) {
        TaskPriority.high => 'priority_high',
        TaskPriority.medium => 'priority_medium',
        TaskPriority.low => 'priority_low',
      });

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationsProvider);
    return ShadDialog(
      title: Text(t.translate(widget.initial == null ? 'add_task' : 'edit_task')),
      actions: [
        ShadButton.secondary(onPressed: () => Navigator.of(context).pop(), child: Text(t.translate('cancel'))),
        ShadButton(onPressed: _save, child: Text(t.translate('save_btn'))),
      ],
      child: Container(
        width: 400,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShadInput(controller: _title, placeholder: Text(t.translate('task_title_placeholder'))),
            const SizedBox(height: 12),
            ShadInput(
              controller: _description,
              placeholder: Text(t.translate('description_optional')),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ShadSelect<TaskPriority>(
                    placeholder: Text(t.translate('priority_label')),
                    initialValue: _priority,
                    onChanged: (value) {
                      if (value != null) setState(() => _priority = value);
                    },
                    options: [
                      for (final priority in TaskPriority.values)
                        ShadOption(value: priority, child: Text(_label(t, priority))),
                    ],
                    selectedOptionBuilder: (context, value) => Text(_label(t, value).toUpperCase()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ShadInput(
                    controller: _estimate,
                    placeholder: Text(t.translate('est_minutes_placeholder')),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
