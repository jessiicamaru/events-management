import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/features/calendar/domain/models/event_model.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_model.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/event_tasks_checklist.dart';

import 'package:habit_tracker/features/calendar/presentation/events_provider.dart';
import 'package:habit_tracker/features/habits/presentation/habits_provider.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/create_event_sheet.dart';
import 'package:habit_tracker/features/calendar/presentation/providers/event_category_provider.dart';
import 'package:habit_tracker/core/utils/time_range_format.dart';
import 'package:habit_tracker/core/widgets/details_sheet.dart';

/// An event's details, in a panel sliding up from the bottom — the same frame a squad
/// session's details use (`DetailsSheet`). It was a centred dialog, so the two looked
/// unrelated. Every field it had is still here: date, time, category, status, tasks, and the
/// focus, edit, delete and close actions. Pops `true` to start a focus session.
class EventDetailsSheet extends ConsumerWidget {
  final EventModel event;
  final HabitModel habit;

  const EventDetailsSheet({super.key, required this.event, required this.habit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeProvider);
    final translations = ref.watch(translationsProvider);
    final localeStr = currentLocale == AppLocale.en ? 'en_US' : 'vi';

    final dateFormat = DateFormat('EEEE, MMM d, yyyy', localeStr);
    final theme = ShadTheme.of(context);

    final categoriesAsync = ref.watch(eventCategoriesProvider(squadId: null));
    String translatedCategory = translations.translate('uncategorized');

    // The event's own category, else its habit's: an event need not have a habit, and one
    // without read "uncategorised" whatever its category was.
    final categoryId = event.categoryId ?? habit.categoryId;
    if (categoryId != null) {
      categoriesAsync.whenData((categories) {
        final cat = categories.where((c) => c.id == categoryId).firstOrNull;
        if (cat != null) {
          translatedCategory = cat.name;
        }
      });
    }

    return DetailsSheet(
      title: translations.translate(event.title),
      subtitle: Text(translations.translate('event_details'), style: theme.textTheme.muted),
      children: [
        DetailRow(
          icon: LucideIcons.calendar,
          label: translations.translate('date'),
          value: dateFormat.format(event.startTime.toLocal()),
        ),
        DetailRow(
          icon: LucideIcons.clock,
          label: translations.translate('time'),
          value: formatTimeRange(
            event.startTime,
            event.endTime,
            nextDayLabel: translations.translate('event_ends_next_day'),
          ),
        ),
        DetailRow(icon: LucideIcons.tag, label: translations.translate('category'), value: translatedCategory),
        DetailRow(
          icon: LucideIcons.checkCircle,
          label: translations.translate('status'),
          value: event.isCompleted ? translations.translate('completed') : translations.translate('pending'),
        ),
        const SizedBox(height: 4),
        EventTasksChecklist(event: event),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ShadButton(
            backgroundColor: event.isCompleted ? theme.colorScheme.destructive : Colors.green,
            hoverBackgroundColor: event.isCompleted
                ? theme.colorScheme.destructive.withValues(alpha: 0.9)
                : Colors.green.withValues(alpha: 0.9),
            onPressed: () {
              if (event.isCompleted) {
                ref.read(eventsProvider.notifier).toggleEvent(event.id, false);
                Navigator.of(context).pop(false);
              } else {
                Navigator.of(context).pop(true); // Return true to start focus session
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(event.isCompleted ? LucideIcons.xCircle : LucideIcons.play, size: 16),
                const SizedBox(width: 8),
                Text(
                  event.isCompleted ? translations.translate('mark_pending') : translations.translate('start_focus'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ShadButton.outline(
                onPressed: () {
                  final habitsAsyncValue = ref.read(habitsProvider);
                  final nav = Navigator.of(context);
                  nav.pop();
                  showModalBottomSheet(
                    context: nav.context,
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    builder: (bottomSheetContext) => Padding(
                      padding: EdgeInsets.only(bottom: MediaQuery.of(bottomSheetContext).viewInsets.bottom),
                      child: CreateEventSheet(habitsAsync: habitsAsyncValue, eventToEdit: event, initialHabit: habit),
                    ),
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.pencil, size: 16),
                    const SizedBox(width: 8),
                    Text(translations.translate('edit')),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ShadButton.destructive(
                onPressed: () async {
                  String? deleteScope;
                  DateTime? originalOccurrenceDate;

                  if (event.recurrenceRule != null || event.parentEventId != null) {
                    deleteScope = await showRecurrenceDeleteOptionDialog(context, translations);
                    if (deleteScope == null) return;
                    originalOccurrenceDate = event.startTime;
                  } else {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => ShadDialog(
                        title: Text(translations.translate('delete_event_confirm_title')),
                        description: Text(translations.translate('delete_event_confirm_desc')),
                        actions: [
                          ShadButton.outline(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: Text(translations.translate('cancel')),
                          ),
                          ShadButton.destructive(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: Text(translations.translate('delete')),
                          ),
                        ],
                      ),
                    );
                    if (confirm != true) return;
                  }

                  if (context.mounted) {
                    try {
                      await ref
                          .read(eventsProvider.notifier)
                          .deleteEvent(
                            event.id,
                            deleteScope: deleteScope,
                            originalOccurrenceDate: originalOccurrenceDate,
                          );
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        ShadToaster.of(
                          context,
                        ).show(ShadToast(title: Text(translations.translate('event_deleted_toast'))));
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ShadToaster.of(context).show(
                          ShadToast.destructive(
                            title: Text(translations.translate('error')),
                            description: Text(e.toString()),
                          ),
                        );
                      }
                    }
                  }
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(LucideIcons.trash2, size: 16),
                    const SizedBox(width: 8),
                    Text(translations.translate('delete')),
                  ],
                ),
              ),
            ),
          ],
        ),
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

Future<String?> showRecurrenceDeleteOptionDialog(BuildContext context, AppTranslations translations) async {
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(translations.translate('delete_recurring_event')),
      content: Text(translations.translate('delete_recurring_event_prompt')),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop('ThisOccurrence'),
          child: Text(translations.translate('this_occurrence')),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop('ThisAndFuture'),
          child: Text(translations.translate('this_and_future_occurrences')),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop('AllOccurrences'),
          child: Text(translations.translate('all_occurrences')),
        ),
        TextButton(onPressed: () => Navigator.of(context).pop(null), child: Text(translations.translate('cancel'))),
      ],
    ),
  );
}
