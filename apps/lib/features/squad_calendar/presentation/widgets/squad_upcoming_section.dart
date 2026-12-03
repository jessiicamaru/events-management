import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_calendar_style.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_sessions_provider.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/widgets/squad_event_sheet.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/widgets/squad_session_sheet.dart';

/// The squad screen's view of its calendar: the coming week, and a way to add to it.
class SquadUpcomingSection extends ConsumerWidget {
  const SquadUpcomingSection({super.key, required this.squadId, required this.squadName, required this.canAdd});

  final String squadId;
  final String squadName;

  /// The caller leads the squad; only the leader adds to its calendar.
  final bool canAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final translations = ref.watch(translationsProvider);
    final locale = ref.watch(localeProvider);
    final sessions = ref.watch(squadUpcomingProvider(squadId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(translations.translate('squad_calendar_title'), style: theme.textTheme.h4)),
            if (canAdd)
              ShadButton.outline(
              size: ShadButtonSize.sm,
              leading: const Icon(LucideIcons.calendarPlus, size: 16),
              onPressed: () => showSquadEventSheet(context, squadId: squadId, squadName: squadName),
              child: Text(translations.translate('squad_calendar_add')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        sessions.when(
          data: (list) => list.isEmpty
              ? Text(translations.translate('squad_calendar_empty'), style: theme.textTheme.muted)
              : Column(
                  children: [
                    for (final session in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ShadCard(
                          padding: const EdgeInsets.all(12),
                          child: InkWell(
                            onTap: () => showSquadSessionSheet(context, session),
                            child: Row(
                              children: [
                                Icon(
                                  session.checkedIn ? LucideIcons.circleCheck : LucideIcons.circle,
                                  size: 20,
                                  color: SquadCalendarStyle.colorOf(session.squadId),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(session.title, style: theme.textTheme.p.copyWith(fontWeight: FontWeight.w600)),
                                      Text(
                                        SquadCalendarStyle.when(locale, session,
                                            nextDayLabel: translations.translate('event_ends_next_day')),
                                        style: theme.textTheme.muted,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  translations.translate('squad_session_done_count', params: {
                                    'done': '${session.doneBy.length}',
                                    'total': '${session.memberCount}',
                                  }),
                                  style: theme.textTheme.small,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => Text(translations.translate('squad_action_failed'), style: theme.textTheme.muted),
        ),
      ],
    );
  }
}
