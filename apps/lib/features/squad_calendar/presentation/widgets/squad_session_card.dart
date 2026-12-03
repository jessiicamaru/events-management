import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/core/utils/time_range_format.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_calendar_style.dart';

/// A squad session on the calendar: its title, a badge naming the squad, and how many
/// members have done it — drawn in the squad's colour, so it never passes for a personal event.
class SquadSessionCard extends ConsumerWidget {
  const SquadSessionCard({super.key, required this.session});

  final SquadSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final translations = ref.watch(translationsProvider);
    final color = SquadCalendarStyle.colorOf(session.squadId);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 40;
        final isTiny = constraints.maxHeight < 25;

        return Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            border: Border.all(color: color.withValues(alpha: 0.35)),
            borderRadius: BorderRadius.circular(6),
          ),
          padding: EdgeInsets.symmetric(horizontal: 6, vertical: isTiny ? 2 : (isCompact ? 3 : 6)),
          clipBehavior: Clip.hardEdge,
          child: OverflowBox(
            alignment: Alignment.topLeft,
            maxHeight: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        session.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.small.copyWith(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (session.checkedIn)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Icon(LucideIcons.circleCheck, size: 14, color: color),
                      ),
                  ],
                ),
                if (!isTiny) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(child: SquadBadge(squadId: session.squadId, name: session.squadName, compact: true)),
                      if (!isCompact) ...[
                        const SizedBox(width: 4),
                        Text(
                          translations.translate('squad_session_done_count', params: {
                            'done': '${session.doneBy.length}',
                            'total': '${session.memberCount}',
                          }),
                          style: theme.textTheme.small.copyWith(fontSize: 10, color: color.withValues(alpha: 0.9)),
                        ),
                      ],
                    ],
                  ),
                ],
                if (!isCompact) ...[
                  const SizedBox(height: 2),
                  Text(
                    formatTimeRange(session.startTime, session.endTime, nextDayLabel: translations.translate('event_ends_next_day')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.small.copyWith(fontSize: 12, height: 1.2, color: color.withValues(alpha: 0.9)),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
