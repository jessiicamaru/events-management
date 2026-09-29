import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/core/utils/time_range_format.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';

/// How squad sessions look wherever they appear: one colour per squad, and a badge naming it.
abstract final class SquadCalendarStyle {
  /// Colours a squad can get; personal events keep the app's own.
  static const List<Color> _colors = [
    Colors.deepPurple,
    Colors.teal,
    Colors.indigo,
    Colors.deepOrange,
    Colors.pink,
    Colors.cyan,
  ];

  /// The same colour for a squad on every screen and every run, so two squads never swap.
  static Color colorOf(String squadId) =>
      _colors[squadId.codeUnits.fold<int>(0, (sum, unit) => sum + unit) % _colors.length];

  /// "Tue 29/09 · 7:00 PM - 1:00 PM +1 day": the session's day, then its times written as
  /// every calendar card writes them.
  static String when(AppLocale locale, SquadSession session, {required String nextDayLabel}) {
    final day = DateFormat('EEE dd/MM', _intl(locale)).format(session.occurrenceDate);
    return '$day · ${formatTimeRange(session.startTime, session.endTime, nextDayLabel: nextDayLabel)}';
  }

  /// "Mon, Wed, Fri" for a weekly rule, in the app's language.
  static String weekdays(AppLocale locale, Set<int> days) {
    // 1 January 2024 was a Monday.
    final format = DateFormat('EEE', _intl(locale));
    return (days.toList()..sort()).map((d) => format.format(DateTime(2024, 1, d))).join(', ');
  }

  static String _intl(AppLocale locale) => locale == AppLocale.en ? 'en_US' : 'vi';
}

/// A small pill naming the squad a session belongs to, in the squad's colour.
class SquadBadge extends StatelessWidget {
  const SquadBadge({super.key, required this.squadId, required this.name, this.compact = false});

  final String squadId;
  final String name;

  /// For the calendar's small cards.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final color = SquadCalendarStyle.colorOf(squadId);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 8, vertical: compact ? 0 : 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.users, size: compact ? 9 : 12, color: color),
          SizedBox(width: compact ? 2 : 4),
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.small.copyWith(
                color: color,
                fontSize: compact ? 9 : 12,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
