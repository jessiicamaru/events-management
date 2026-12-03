import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/assistant/domain/assistant_models.dart';
import 'package:habit_tracker/features/assistant/presentation/assistant_labels.dart';

/// A change the assistant suggested — a new repeating session, or moving or deleting one
/// session — with the only way it reaches the calendar: the user's tap on its button. Once
/// applied, the same card can take it back, except a delete.
class AssistantProposalCard extends ConsumerWidget {
  const AssistantProposalCard({
    super.key,
    required this.proposal,
    required this.busy,
    required this.onApply,
    required this.onDismiss,
    required this.onUndo,
  });

  final AssistantProposal proposal;

  /// A tap on this card is being handled; its buttons wait.
  final bool busy;
  final VoidCallback onApply;
  final VoidCallback onDismiss;
  final VoidCallback onUndo;

  /// Clashing event names listed on the card; the day count covers the rest.
  static const int _maxClashTitles = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final t = ref.watch(translationsProvider);
    final p = proposal;
    final clashTitles = p.conflicts.map((c) => c.title).toSet().take(_maxClashTitles).join(', ');

    Widget line(IconData icon, String text, {Color? color}) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Icon(icon, size: 15, color: color ?? theme.colorScheme.mutedForeground),
              const SizedBox(width: 8),
              Expanded(child: Text(text, style: theme.textTheme.small.copyWith(color: color))),
            ],
          ),
        );

    /// "Tue 29/09 · 18:00–18:45".
    String when(DateTime date, String start, String end) => '${AssistantLabels.date(t, date)} · $start–$end';

    Widget? habit() => p.habitName == null
        ? null
        : line(LucideIcons.repeat, t.translate('assistant_proposal_on_habit', params: {'habit': p.habitName!}));

    Widget clash(String none, String some) => p.conflicts.isEmpty
        ? line(LucideIcons.circleCheck, t.translate(none))
        : line(
            LucideIcons.triangleAlert,
            t.translate(some, params: {'n': '${p.conflicts.length}', 'titles': clashTitles}),
            color: theme.colorScheme.destructive,
          );

    final (IconData icon, Color iconColor, List<Widget> body) = switch (p.kind) {
      AssistantProposalKind.create => (
          LucideIcons.calendarPlus,
          theme.colorScheme.primary,
          [
            line(LucideIcons.clock, '${AssistantLabels.days(t, p.days)} · ${p.start}–${p.end}'),
            line(LucideIcons.calendarDays,
                t.translate('assistant_proposal_from', params: {'date': AssistantLabels.date(t, p.firstDate)})),
            line(
              LucideIcons.repeat,
              p.habitName == null
                  ? t.translate('assistant_proposal_new_habit')
                  : t.translate('assistant_proposal_on_habit', params: {'habit': p.habitName!}),
            ),
            clash('assistant_proposal_no_clash', 'assistant_proposal_clashes'),
          ],
        ),
      AssistantProposalKind.move => (
          LucideIcons.calendarClock,
          theme.colorScheme.primary,
          [
            if (p.fromDate != null)
              line(
                LucideIcons.clock,
                t.translate('assistant_proposal_move_from',
                    params: {'when': when(p.fromDate!, p.fromStart ?? '', p.fromEnd ?? '')}),
              ),
            line(LucideIcons.arrowRight,
                t.translate('assistant_proposal_move_to', params: {'when': when(p.firstDate, p.start, p.end)})),
            ?habit(),
            clash('assistant_proposal_move_free', 'assistant_proposal_move_clashes'),
          ],
        ),
      AssistantProposalKind.delete => (
          LucideIcons.calendarX,
          theme.colorScheme.destructive,
          [
            line(LucideIcons.clock, when(p.firstDate, p.start, p.end)),
            ?habit(),
            line(LucideIcons.triangleAlert, t.translate('assistant_proposal_delete_warning'),
                color: theme.colorScheme.destructive),
          ],
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ShadCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 8),
                Expanded(child: Text(p.title, style: theme.textTheme.large)),
              ],
            ),
            ...body,
            const SizedBox(height: 12),
            _Actions(proposal: p, busy: busy, onApply: onApply, onDismiss: onDismiss, onUndo: onUndo),
          ],
        ),
      ),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({
    required this.proposal,
    required this.busy,
    required this.onApply,
    required this.onDismiss,
    required this.onUndo,
  });

  final AssistantProposal proposal;
  final bool busy;
  final VoidCallback onApply;
  final VoidCallback onDismiss;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final t = ref.watch(translationsProvider);
    final kind = proposal.kind;

    Widget status(IconData icon, String key) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: theme.colorScheme.mutedForeground),
            const SizedBox(width: 6),
            Text(t.translate(key), style: theme.textTheme.muted),
          ],
        );

    const Widget spinner = SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2));

    return switch (proposal.status) {
      AssistantProposalStatus.pending => Row(
          children: [
            Expanded(
              child: switch (kind) {
                AssistantProposalKind.create => ShadButton(
                    onPressed: busy ? null : onApply,
                    leading: busy ? spinner : const Icon(LucideIcons.plus, size: 16),
                    child: Text(t.translate('assistant_proposal_add')),
                  ),
                AssistantProposalKind.move => ShadButton(
                    onPressed: busy ? null : onApply,
                    leading: busy ? spinner : const Icon(LucideIcons.arrowRight, size: 16),
                    child: Text(t.translate('assistant_proposal_move')),
                  ),
                AssistantProposalKind.delete => ShadButton.destructive(
                    onPressed: busy ? null : onApply,
                    leading: busy ? spinner : const Icon(LucideIcons.trash2, size: 16),
                    child: Text(t.translate('assistant_proposal_delete')),
                  ),
              },
            ),
            const SizedBox(width: 8),
            ShadButton.outline(
              onPressed: busy ? null : onDismiss,
              child: Text(t.translate(
                  kind == AssistantProposalKind.delete ? 'assistant_proposal_keep' : 'assistant_proposal_dismiss')),
            ),
          ],
        ),
      AssistantProposalStatus.applied => Row(
          children: [
            Icon(LucideIcons.circleCheck, size: 16, color: theme.colorScheme.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                t.translate(switch (kind) {
                  AssistantProposalKind.create => 'assistant_proposal_added',
                  AssistantProposalKind.move => 'assistant_proposal_moved',
                  AssistantProposalKind.delete => 'assistant_proposal_deleted',
                }),
                style: theme.textTheme.small,
              ),
            ),
            if (proposal.canUndo)
              ShadButton.ghost(
                size: ShadButtonSize.sm,
                onPressed: busy ? null : onUndo,
                child: Text(t.translate('assistant_proposal_undo')),
              ),
          ],
        ),
      AssistantProposalStatus.dismissed => status(
          LucideIcons.x,
          kind == AssistantProposalKind.delete ? 'assistant_proposal_kept' : 'assistant_proposal_dismissed',
        ),
      AssistantProposalStatus.undone => status(
          LucideIcons.undo2,
          kind == AssistantProposalKind.move ? 'assistant_proposal_moved_back' : 'assistant_proposal_undone',
        ),
    };
  }
}
