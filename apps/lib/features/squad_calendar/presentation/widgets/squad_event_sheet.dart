import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import 'package:habit_tracker/core/utils/event_time_range.dart';
import 'package:habit_tracker/features/calendar/presentation/providers/event_category_provider.dart';
import 'package:habit_tracker/features/settings/presentation/providers/app_settings_provider.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_calendar_style.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_sessions_provider.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/widgets/squad_tasks_editor.dart';

/// Opens the form that adds an event to [squadId]'s calendar, or with [editing] changes one.
Future<void> showSquadEventSheet(
  BuildContext context, {
  required String squadId,
  required String squadName,
  SquadSession? editing,
}) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: SquadEventSheet(squadId: squadId, squadName: squadName, editing: editing),
      ),
    );

/// The repeat choices, named as the personal form names them. Only those a squad event can
/// have: every day, or on weekdays — at most one session a day (`SquadEventRules` on the server).
enum SquadRepeatPreset { none, daily, weekdays, weekly, custom }

/// Adds an event to a squad's calendar, or changes one — for a series, every session of it.
///
/// Laid out as the personal event form (`CreateEventSheet`) is: same header, sections, time
/// row and repeat menu, so the two read as one form. What a squad event cannot have — a habit,
/// tasks, a target duration, reminders — is simply not offered.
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
  late SquadRepeatPreset _preset;

  /// The days a custom weekly repeat runs on; 1 = Monday … 7 = Sunday.
  late Set<int> _customDays;
  String? _categoryId;

  /// The event's tasks as the form holds them; saving replaces the event's list with these.
  List<SquadTaskDraft> _tasks = const [];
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
      _customDays = SquadEventDraft.weekdaysOf(editing.recurrenceRule);
      _preset = _presetOf(editing.recurrenceRule, _customDays, start.weekday);
      _categoryId = editing.categoryId;
      _tasks = [for (final task in editing.tasks) SquadTaskDraft.of(task)];
    } else {
      final next = clock.now().add(const Duration(hours: 1));
      _title = TextEditingController();
      _date = DateTime(next.year, next.month, next.day);
      _start = TimeOfDay(hour: next.hour, minute: 0);
      _end = TimeOfDay.fromDateTime(DateTime(2000, 1, 1, next.hour).add(_defaultLength));
      _preset = SquadRepeatPreset.none;
      _customDays = {};
    }
  }

  static SquadRepeatPreset _presetOf(String? rule, Set<int> days, int startWeekday) {
    switch (SquadEventRepeat.of(rule)) {
      case SquadEventRepeat.none:
        return SquadRepeatPreset.none;
      case SquadEventRepeat.daily:
        return SquadRepeatPreset.daily;
      case SquadEventRepeat.weekly:
        if (days.length == SquadEventDraft.workingDays.length && days.containsAll(SquadEventDraft.workingDays)) {
          return SquadRepeatPreset.weekdays;
        }
        if (days.isEmpty || (days.length == 1 && days.single == startWeekday)) return SquadRepeatPreset.weekly;
        return SquadRepeatPreset.custom;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  /// The picked day and times; an end before the start runs past midnight.
  EventTimeRange get _range => EventTimeRange.of(_date, _start, _end);

  SquadEventDraft _draft(EventTimeRange range) {
    final (repeat, days) = switch (_preset) {
      SquadRepeatPreset.none => (SquadEventRepeat.none, <int>{}),
      SquadRepeatPreset.daily => (SquadEventRepeat.daily, <int>{}),
      SquadRepeatPreset.weekdays => (SquadEventRepeat.weekly, SquadEventDraft.workingDays),
      SquadRepeatPreset.weekly => (SquadEventRepeat.weekly, {_date.weekday}),
      SquadRepeatPreset.custom => (SquadEventRepeat.weekly, _customDays),
    };
    return SquadEventDraft(
      title: _title.text,
      startTime: range.start,
      endTime: range.end,
      repeat: repeat,
      weekdays: days,
      categoryId: _categoryId,
      tasks: _tasks,
    );
  }

  void _toast(String key) =>
      ShadToaster.of(context).show(ShadToast.destructive(title: Text(ref.read(translationsProvider).translate(key))));

  Future<void> _save() async {
    final range = _range;
    if (_title.text.trim().isEmpty) return _toast('event_title_empty');
    if (range.isEmpty) return _toast('event_time_same');

    setState(() => _busy = true);
    try {
      final actions = ref.read(squadCalendarActionsProvider);
      if (_isEditing) {
        await actions.update(widget.editing!.eventId, _draft(range));
      } else {
        await actions.create(widget.squadId, _draft(range));
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('squad_action_failed');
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

  /// As in the personal form: a new start moves the end to an hour later.
  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(context: context, initialTime: _start);
    if (picked == null) return;
    setState(() {
      _start = picked;
      _end = TimeOfDay(hour: (picked.hour + 1) % TimeOfDay.hoursPerDay, minute: picked.minute);
    });
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(context: context, initialTime: _end);
    if (picked != null) setState(() => _end = picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final translations = ref.watch(translationsProvider);
    final locale = ref.watch(localeProvider);
    final brandColor = AppTheme.getBrandColor(ref.watch(appSettingsProvider).primaryColor);
    final localeStr = locale == AppLocale.en ? 'en_US' : 'vi';
    final categories = ref.watch(eventCategoriesProvider(squadId: widget.squadId)).value ?? const [];
    final weekdayName = DateFormat('EEEE', localeStr).format(_date);

    Widget label(String key) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(translations.translate(key), style: theme.textTheme.small.copyWith(fontWeight: FontWeight.w600)),
        );

    Widget timeButton(TimeOfDay time, VoidCallback onPressed, {String? note}) => Expanded(
          child: ShadButton.outline(
            onPressed: _busy ? null : onPressed,
            child: Row(
              children: [
                const Icon(LucideIcons.clock, size: 16),
                const SizedBox(width: 8),
                Text(time.format(context)),
                if (note != null) ...[
                  const SizedBox(width: 6),
                  Text(note, style: theme.textTheme.muted),
                ],
              ],
            ),
          ),
        );

    String presetLabel(SquadRepeatPreset preset) => switch (preset) {
          SquadRepeatPreset.none => translations.translate('does_not_repeat'),
          SquadRepeatPreset.daily => translations.translate('every_day'),
          SquadRepeatPreset.weekdays => translations.translate('every_weekday'),
          SquadRepeatPreset.weekly => '${translations.translate('every_week')} $weekdayName',
          SquadRepeatPreset.custom => translations.translate('custom_dots'),
        };

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              color: brandColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Row(
                    children: [
                      Text(
                        translations.translate(_isEditing ? 'squad_event_edit' : 'squad_event_new'),
                        style: theme.textTheme.h4.copyWith(color: Colors.white),
                      ),
                      const Spacer(),
                      ShadButton.ghost(
                        size: ShadButtonSize.sm,
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Icon(LucideIcons.x, size: 18, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SquadBadge(squadId: widget.squadId, name: widget.squadName),
                  if (_isEditing && widget.editing!.repeats) ...[
                    const SizedBox(height: 6),
                    Text(translations.translate('squad_event_series_note'), style: theme.textTheme.muted),
                  ],
                  const SizedBox(height: 16),

                  // Where the personal form has its tasks: before the title.
                  SquadTasksEditor(
                    tasks: _tasks,
                    enabled: !_busy,
                    onChanged: (tasks) => setState(() => _tasks = tasks),
                  ),
                  const SizedBox(height: 16),

                  label('title'),
                  ShadInput(
                    controller: _title,
                    enabled: !_busy,
                    placeholder: Text(translations.translate('event_title_placeholder')),
                  ),
                  const SizedBox(height: 16),

                  if (categories.isNotEmpty) ...[
                    label('category'),
                    SizedBox(
                      width: double.infinity,
                      child: ShadSelect<String>(
                        placeholder: Text(translations.translate('select_category')),
                        // An empty id is "no category": a select cannot offer null as a choice.
                        initialValue: _categoryId ?? '',
                        enabled: !_busy,
                        onChanged: (value) =>
                            setState(() => _categoryId = (value == null || value.isEmpty) ? null : value),
                        options: [
                          ShadOption(value: '', child: Text(translations.translate('uncategorized'))),
                          for (final category in categories) ShadOption(value: category.id, child: Text(category.name)),
                        ],
                        selectedOptionBuilder: (context, value) => Text(
                          categories.where((c) => c.id == value).firstOrNull?.name ??
                              translations.translate('uncategorized'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  label('date'),
                  ShadButton.outline(
                    width: double.infinity,
                    onPressed: _busy ? null : _pickDate,
                    child: Row(
                      children: [
                        const Icon(LucideIcons.calendar, size: 16),
                        const SizedBox(width: 8),
                        Text(DateFormat('EEEE, MMM d, yyyy', localeStr).format(_date)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  label('time'),
                  Row(
                    children: [
                      timeButton(_start, _pickStartTime),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text('→', style: theme.textTheme.p),
                      ),
                      timeButton(_end, _pickEndTime,
                          note: _range.endsNextDay ? translations.translate('event_ends_next_day') : null),
                    ],
                  ),
                  const SizedBox(height: 16),

                  label('repeat'),
                  SizedBox(
                    width: double.infinity,
                    child: ShadSelect<SquadRepeatPreset>(
                      initialValue: _preset,
                      enabled: !_busy,
                      onChanged: (preset) {
                        if (preset == null) return;
                        setState(() {
                          _preset = preset;
                          if (preset == SquadRepeatPreset.custom && _customDays.isEmpty) _customDays = {_date.weekday};
                        });
                      },
                      options: [
                        for (final preset in SquadRepeatPreset.values)
                          ShadOption(value: preset, child: Text(presetLabel(preset))),
                      ],
                      selectedOptionBuilder: (context, preset) => Text(presetLabel(preset)),
                    ),
                  ),
                  if (_preset == SquadRepeatPreset.custom) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                          _DayChoice(
                            label: SquadCalendarStyle.weekdays(locale, {day}),
                            selected: _customDays.contains(day),
                            onTap: _busy
                                ? null
                                : () => setState(() {
                                      final days = {..._customDays};
                                      // A weekly repeat needs a day; the last one stays.
                                      if (days.contains(day) && days.length > 1) {
                                        days.remove(day);
                                      } else {
                                        days.add(day);
                                      }
                                      _customDays = days;
                                    }),
                          ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 28),
                  ShadButton(
                    width: double.infinity,
                    onPressed: _busy ? null : _save,
                    child: _busy
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(translations.translate(_isEditing ? 'update_event_btn' : 'create_event_btn')),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A weekday that is on or off, for a custom weekly repeat.
class _DayChoice extends StatelessWidget {
  const _DayChoice({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => selected
      ? ShadButton(size: ShadButtonSize.sm, onPressed: onTap, child: Text(label))
      : ShadButton.outline(size: ShadButtonSize.sm, onPressed: onTap, child: Text(label));
}
