import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/features/squads/presentation/providers/squad_pokes_provider.dart';

/// Shows a poke or reaction another member sent, on whichever tab the user is on. Before, a poke
/// was only a line in the squad's chat, seen by whoever had it open.
class SquadPokeListener extends ConsumerWidget {
  const SquadPokeListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(squadPokesProvider, (_, poke) {
      if (poke == null) return;
      final translations = ref.read(translationsProvider);
      final text = poke.emoji == null
          ? translations.translate('squad_poke_received', params: {'name': poke.fromName})
          : translations.translate('squad_reaction_received', params: {'name': poke.fromName, 'emoji': poke.emoji!});
      ShadToaster.maybeOf(context)?.show(ShadToast(description: Text(text)));
    });
    return child;
  }
}
