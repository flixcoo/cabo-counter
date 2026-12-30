import 'package:cabo_counter/core/app_icons.dart';
import 'package:cabo_counter/core/custom_theme.dart';
import 'package:cabo_counter/core/enums.dart';
import 'package:cabo_counter/data/dto/import_result.dart';
import 'package:cabo_counter/l10n/generated/app_localizations.dart';
import 'package:cabo_counter/presentation/components/widgets/popups/custom_popup_action.dart';
import 'package:cabo_counter/services/data_transfer_service.dart';
import 'package:cabo_counter/services/popup_service.dart';
import 'package:cabo_counter/services/vibration_service.dart';
import 'package:material_ui/material_ui.dart';

/// Informs the user about the result of an import.
class ImportFeedbackService {
  ImportFeedbackService._();

  /// Shows a dialog with the [result]. If games already exist locally, the user
  /// can overwrite them.
  static Future<void> show(
    BuildContext context,
    ImportResult result, {
    required VoidCallback onSessionsUpdated,
    VoidCallback? onBeforeOverwrite,
  }) async {
    final loc = AppLocalizations.of(context);
    var status = result.status;
    if (status == ImportStatus.canceled) return;

    if (status == ImportStatus.duplicatesFound) {
      if (!await _confirmOverwrite(context, result) || !context.mounted) return;

      onBeforeOverwrite?.call();
      final success = await DataTransferService.overwriteGameSessionsInDb(
        context,
        result.duplicates,
      );
      onSessionsUpdated();
      if (!context.mounted) return;
      status = success ? ImportStatus.success : ImportStatus.genericError;
    }

    final (title, message) = switch (status) {
      ImportStatus.success => (
        loc.import_success_title,
        loc.import_success_message,
      ),
      ImportStatus.validationError => (
        loc.import_validation_error_title,
        loc.import_validation_error_message,
      ),
      ImportStatus.formatError => (
        loc.import_format_error_title,
        loc.import_format_error_message,
      ),
      _ => (loc.import_generic_error_title, loc.import_generic_error_message),
    };

    final success = status == ImportStatus.success;
    success
        ? VibrationService.successNotification()
        : VibrationService.errorNotification();

    await PopupService.showInfoPopup(
      context: context,
      icon: success ? AppIcons.success : AppIcons.error,
      iconColor: success ? CustomTheme.primaryColor : CustomTheme.red,
      title: title,
      message: message,
    );
  }

  /// Lists the already existing games and asks whether to overwrite them.
  static Future<bool> _confirmOverwrite(
    BuildContext context,
    ImportResult result,
  ) async {
    final loc = AppLocalizations.of(context);

    const displayedGamesAmount = 3;
    final duplicateGamesAmount = result.duplicates.length;
    final hiddenGamesAmount = duplicateGamesAmount - displayedGamesAmount;

    VibrationService.warningNotification();
    return await PopupService.showSelectionPopup<bool>(
          context: context,
          icon: AppIcons.duplicate,
          iconColor: CustomTheme.kamikazeColor,
          title: loc.import_duplicates_title,
          content: Column(
            spacing: 20,
            children: [
              Text(
                loc.import_new_games_message(
                  result.importedAmount + duplicateGamesAmount,
                  result.importedAmount,
                  duplicateGamesAmount,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final game in result.duplicates.take(
                    displayedGamesAmount,
                  ))
                    Text(
                      game.title.trim(),
                      textAlign: TextAlign.start,
                      style: const TextStyle(fontSize: 14),
                    ),
                  if (hiddenGamesAmount > 0)
                    Text(
                      loc.import_more_games(hiddenGamesAmount),
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontSize: 14,
                        color: CustomTheme.textColor.withAlpha(150),
                      ),
                    ),
                ],
              ),
              Text(loc.overwrite_games_message(duplicateGamesAmount)),
            ],
          ),
          actions: [
            CustomPopupAction(
              label: loc.overwrite,
              isDestructive: true,
              returnValue: true,
            ),
            CustomPopupAction(
              label: loc.skip,
              style: CustomPopupActionStyle.secondary,
              returnValue: false,
            ),
          ],
        ) ??
        false;
  }
}
