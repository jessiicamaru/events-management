import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/calendar/domain/models/event_task_model.dart';
import 'package:habit_tracker/features/calendar/presentation/providers/event_tasks_provider.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/task_form_dialog.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/task_priority_badge.dart';

class EventTasksEditor extends ConsumerStatefulWidget {
  final String? eventId;
  final List<EventTaskModel>? localTasks;
  final ValueChanged<List<EventTaskModel>>? onLocalTasksChanged;

  const EventTasksEditor({
    super.key,
    this.eventId,
    this.localTasks,
    this.onLocalTasksChanged,
  });

  @override
  ConsumerState<EventTasksEditor> createState() => _EventTasksEditorState();
}

class _EventTasksEditorState extends ConsumerState<EventTasksEditor> {
  late List<EventTaskModel> _localTasks;

  @override
  void initState() {
    super.initState();
    _localTasks = widget.localTasks != null ? List.from(widget.localTasks!) : [];
  }

  @override
  void didUpdateWidget(covariant EventTasksEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.eventId == null && widget.localTasks != null && oldWidget.localTasks != widget.localTasks) {
      _localTasks = List.from(widget.localTasks!);
    }
  }

  bool get _isLocalMode => widget.eventId == null;

  void _updateLocalTasks(List<EventTaskModel> newTasks) {
    setState(() {
      _localTasks = newTasks;
    });
    widget.onLocalTasksChanged?.call(_localTasks);
  }

  @override
  Widget build(BuildContext context) {
    final translations = ref.watch(translationsProvider);
    final theme = ShadTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              translations.translate('event_tasks_title'),
              style: theme.textTheme.small.copyWith(fontWeight: FontWeight.w600),
            ),
            ShadButton.ghost(
              size: ShadButtonSize.sm,
              onPressed: () => _showTaskDialog(context),
              child: Row(
                children: [
                  const Icon(LucideIcons.plus, size: 16),
                  const SizedBox(width: 4),
                  Text(translations.translate('add_task')),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.border),
            borderRadius: theme.radius,
          ),
          child: _isLocalMode ? _buildLocalList(theme, translations) : _buildRemoteList(theme, translations),
        ),
      ],
    );
  }

  Widget _buildLocalList(ShadThemeData theme, dynamic translations) {
    if (_localTasks.isEmpty) {
      return _buildEmptyState(theme, translations);
    }
    return _buildReorderableList(_localTasks, theme, translations);
  }

  Widget _buildRemoteList(ShadThemeData theme, dynamic translations) {
    final tasksAsync = ref.watch(eventTasksProvider(widget.eventId!));
    
    return tasksAsync.when(
      data: (tasks) {
        if (tasks.isEmpty) {
          return _buildEmptyState(theme, translations);
        }
        return _buildReorderableList(tasks, theme, translations);
      },
      loading: () => const Padding(
        padding: EdgeInsets.all(16.0),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (err, stack) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text('Error: $err'),
      ),
    );
  }

  Widget _buildEmptyState(ShadThemeData theme, dynamic translations) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Center(
        child: Text(
          translations.translate('no_tasks_yet'),
          style: theme.textTheme.muted,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildReorderableList(List<EventTaskModel> tasks, ShadThemeData theme, dynamic translations) {
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tasks.length,
      onReorder: (oldIndex, newIndex) {
        if (oldIndex < newIndex) {
          newIndex -= 1;
        }
        if (_isLocalMode) {
          final item = _localTasks.removeAt(oldIndex);
          _localTasks.insert(newIndex, item);
          for (int i = 0; i < _localTasks.length; i++) {
            _localTasks[i] = _localTasks[i].copyWith(order: i);
          }
          _updateLocalTasks(_localTasks);
        } else {
          ref.read(eventTasksProvider(widget.eventId!).notifier).reorderTasks(oldIndex, newIndex);
        }
      },
      itemBuilder: (context, index) {
        final task = tasks[index];
        return Container(
          key: ValueKey(task.id),
          decoration: BoxDecoration(
            border: index < tasks.length - 1
                ? Border(bottom: BorderSide(color: theme.colorScheme.border))
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(LucideIcons.gripVertical, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                ShadCheckbox(
                  value: task.isCompleted,
                  onChanged: (val) {
                    if (_isLocalMode) {
                      final updated = _localTasks.map((t) => t.id == task.id ? t.copyWith(isCompleted: val) : t).toList();
                      _updateLocalTasks(updated);
                    } else {
                      ref.read(eventTasksProvider(widget.eventId!).notifier).toggleTask(task.id, val);
                    }
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title, 
                        style: theme.textTheme.small.copyWith(
                          fontWeight: FontWeight.w500,
                          decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                          color: task.isCompleted ? theme.colorScheme.mutedForeground : null,
                        )
                      ),
                      if (task.estimatedMinutes != null)
                        Text('${task.estimatedMinutes} ${translations.translate('minutes_short')}', style: theme.textTheme.muted),
                    ],
                  ),
                ),
                TaskPriorityBadge(priority: task.priority),
                ShadButton.ghost(
                  size: ShadButtonSize.sm,
                  onPressed: () => _showTaskDialog(context, task: task),
                  child: const Icon(LucideIcons.pencil, size: 16),
                ),
                ShadButton.ghost(
                  size: ShadButtonSize.sm,
                  onPressed: () {
                    if (_isLocalMode) {
                      final updated = _localTasks.where((t) => t.id != task.id).toList();
                      _updateLocalTasks(updated);
                    } else {
                      ref.read(eventTasksProvider(widget.eventId!).notifier).deleteTask(task.id);
                    }
                  },
                  child: const Icon(LucideIcons.trash, size: 16, color: Colors.red),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showTaskDialog(BuildContext context, {EventTaskModel? task}) async {
    final value = await showTaskFormDialog(
      context,
      initial: task == null
          ? null
          : TaskFormValue(
              title: task.title,
              description: task.description,
              priority: task.priority,
              estimatedMinutes: task.estimatedMinutes,
            ),
    );
    if (value == null || !mounted) return;

    if (task != null) {
      final updated = task.copyWith(
        title: value.title,
        description: value.description,
        priority: value.priority,
        estimatedMinutes: value.estimatedMinutes,
      );
      if (_isLocalMode) {
        _updateLocalTasks(_localTasks.map((t) => t.id == task.id ? updated : t).toList());
      } else {
        ref.read(eventTasksProvider(widget.eventId!).notifier).updateTask(updated);
      }
      return;
    }

    final newTask = EventTaskModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      eventId: widget.eventId ?? 'temp',
      title: value.title,
      description: value.description,
      order: 999,
      priority: value.priority,
      estimatedMinutes: value.estimatedMinutes,
      isCompleted: false,
    );
    if (_isLocalMode) {
      _updateLocalTasks([..._localTasks, newTask]);
    } else {
      ref.read(eventTasksProvider(widget.eventId!).notifier).addTask(newTask);
    }
  }
}
