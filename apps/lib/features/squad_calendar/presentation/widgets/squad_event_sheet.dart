import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_calendar_style.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_sessions_provider.dart';

/// Opens the form that adds an event to [squadId]'s calendar, or with [editing] changes one.
Future<void> showSquadEventSheet(
  BuildContext context, {
  required String squadId,
  required String squadName,
  SquadSession? editing,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: SquadEventSheet(squadId: squadId, squadName: squadName, editing: editing),
      ),
    );

/// Adds an event to a squad's calendar, or changes one — for a series, every session of it.
class SquadEventSheet extends ConsumerStatefulWidget {
  const SquadEventSheet({super.key, required this.squadId, required this.squadName, this.editing});

  final String squadId;
  final String squadName;
  final SquadSession? editing;

  @override
  ConsumerState<SquadEventSheet> createState() => _SquadEventSheetState();
}

class _SquadEventSheetState extends ConsumerState<SquadEventSheet> {
  static const Duration _defaultLength = Duration(hours: 1);

  late final TextEditingController _title;
  late DateTime _date;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late SquadEventRepeat _repeat;
  late Set<int> _weekdays;
  String? _error;
  bool _busy = false;

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      final start = editing.startTime.toLocal();
      final end = editing.endTime.toLocal();
      _title = TextEditingController(text: editing.title);
      _date = DateTime(start.year, start.month, start.day);
      _start = TimeOfDay.fromDateTime(start);
      _end = TimeOfDay.fromDateTime(end);
      _repeat = SquadEventRepeat.of(editing.recurrenceRule);
      _weekdays = SquadEventDraft.weekdaysOf(editing.recurrenceRule);
    } else {
      final next = clock.now().add(const Duration(hours: 1));
      _title = TextEditingController();
      _date = DateTime(next.year, next.month, next.day);
      _start = TimeOfDay(hour: next.hour, minute: 0);
      _end = TimeOfDay.fromDateTime(DateTime(2000, 1, 1, next.hour).add(_defaultLength));
      _repeat = SquadEventRepeat.none;
      _weekdays = {};
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  DateTime _at(TimeOfDay time) => DateTime(_date.year, _date.month, _date.day, time.hour, time.minute);

  Future<void> _save() async {
    final translations = ref.read(translationsProvider);
    final start = _at(_start);
    final end = _at(_end);
    if (_title.text.trim().isEmpty) return setState(() => _error = translations.translate('squad_event_title_required'));
    if (!end.isAfter(start)) return setState(() => _error = translations.translate('squad_event_end_before_start'));

    final draft = SquadEventDraft(
      title: _title.text,
      startTime: start,
      endTime: end,
      repeat: _repeat,
      weekdays: _weekdays,
    );

    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final actions = ref.read(squadCalendarActionsProvider);
      if (_isEditing) {
        await actions.update(widget.editing!.eventId, draft);
      } else {
        await actions.create(widget.squadId, draft);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = translations.translate('squad_action_failed');
        });
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year - 1),
      lastDate: DateTime(_date.year + 2),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime({required bool start}) async {
    final picked = await showTimePicker(context: context, initialTime: start ? _start : _end);
    if (picked == null) return;
    setState(() => start ? _start = picked : _end = picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final translations = ref.watch(translationsProvider);
    final locale = ref.watch(localeProvider);
    final materialLocalizations = MaterialLocalizations.of(context);

    Widget field(String label, String value, VoidCallback onTap) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.muted),
              const SizedBox(height: 4),
              ShadButton.outline(onPressed: _busy ? null : onTap, child: Text(value)),
            ],
          ),
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SquadBadge(squadId: widget.squadId, name: widget.squadName),
            const SizedBox(height: 10),
            Text(translations.translate(_isEditing ? 'squad_event_edit' : 'squad_event_new'), style: theme.textTheme.h4),
            if (_isEditing && widget.editing!.repeats) ...[
              const SizedBox(height: 4),
              Text(translations.translate('squad_event_series_note'), style: theme.textTheme.muted),
            ],
            const SizedBox(height: 16),
            ShadInput(
              controller: _title,
              placeholder: Text(translations.translate('squad_event_title_hint')),
              enabled: !_busy,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                field(translations.translate('squad_event_date'),
                    materialLocalizations.formatShortDate(_date), _pickDate),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                field(translations.translate('squad_event_start'), _start.format(context), () => _pickTime(start: true)),
                const SizedBox(width: 12),
                field(translations.translate('squad_event_end'), _end.format(context), () => _pickTime(start: false)),
              ],
            ),
            const SizedBox(height: 16),
            Text(translations.translate('squad_event_repeat'), style: theme.textTheme.muted),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                for (final repeat in SquadEventRepeat.values)
                  _Choice(
                    label: translations.translate('squad_event_repeat_${repeat.name}'),
                    selected: _repeat == repeat,
                    onTap: _busy ? null : () => setState(() => _repeat = repeat),
                  ),
              ],
            ),
            if (_repeat == SquadEventRepeat.weekly) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                    _Choice(
                      label: SquadCalendarStyle.weekdays(locale, {day}),
                      selected: _weekdays.contains(day) || (_weekdays.isEmpty && day == _date.weekday),
                      onTap: _busy
                          ? null
                          : () => setState(() {
                                final days = _weekdays.isEmpty ? {_date.weekday} : {..._weekdays};
                                days.contains(day) ? days.remove(day) : days.add(day);
                                _weekdays = days;
                              }),
                    ),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: theme.textTheme.small.copyWith(color: theme.colorScheme.destructive)),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ShadButton(
                onPressed: _busy ? null : _save,
                child: Text(translations.translate('squad_event_save')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A pill that is on or off.
class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => selected
      ? ShadButton(size: ShadButtonSize.sm, onPressed: onTap, child: Text(label))
      : ShadButton.outline(size: ShadButtonSize.sm, onPressed: onTap, child: Text(label));
}
