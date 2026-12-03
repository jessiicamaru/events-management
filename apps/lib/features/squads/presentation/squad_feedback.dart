import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/core/network/api_error.dart';

/// Says that a squad action failed, with the server's reason when it gave one.
void showSquadError(BuildContext context, AppTranslations translations, Object error) {
  ShadToaster.maybeOf(context)?.show(ShadToast.destructive(
    title: Text(translations.translate('squad_action_failed')),
    description: serverMessage(error) == null ? null : Text(serverMessage(error)!),
  ));
}

/// Says that a squad action went through.
void showSquadDone(BuildContext context, String message) {
  ShadToaster.maybeOf(context)?.show(ShadToast(description: Text(message)));
}
