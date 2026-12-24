import 'package:cabo_counter/core/adaptive_sheet_route.dart';
import 'package:cabo_counter/core/app_routes.dart';
import 'package:cabo_counter/l10n/generated/app_localizations.dart';
import 'package:cabo_counter/presentation/components/widgets/custom_snack_bar.dart';
import 'package:cabo_counter/presentation/views/feedback/error_feedback_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

class ErrorFeedbackService {
  ErrorFeedbackService._();

  static final navigatorKey = GlobalKey<NavigatorState>();
  static final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  static const _cooldown = Duration(seconds: 30);
  static const _snackbarDuration = Duration(seconds: 8);

  static DateTime? _lastShown;
  static bool _isSnackBarVisible = false;
  static bool _isFormOpen = false;

  /// Hook for [SentryFlutterOptions.beforeSend].
  /// Never modifies or drops the event.
  static SentryEvent? beforeSend(SentryEvent event, Hint hint) {
    if (_isError(event) && _canShow()) {
      final eventId = event.eventId;
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _showSnackBar(eventId))
        ..ensureVisualUpdate();
    }
    return event;
  }

  static bool _isError(SentryEvent event) {
    final hasException =
        event.throwable != null || (event.exceptions?.isNotEmpty ?? false);
    final level = event.level ?? SentryLevel.error;
    return hasException &&
        (level == SentryLevel.error || level == SentryLevel.fatal);
  }

  static bool _canShow() {
    if (_isSnackBarVisible || _isFormOpen) return false;
    final lastShown = _lastShown;
    return lastShown == null ||
        DateTime.now().difference(lastShown) > _cooldown;
  }

  static void _showSnackBar(SentryId eventId) {
    final messenger = scaffoldMessengerKey.currentState;
    final context = navigatorKey.currentContext;
    if (messenger == null || context == null || !_canShow()) return;

    final loc = AppLocalizations.of(context);
    _lastShown = DateTime.now();
    _isSnackBarVisible = true;

    messenger
        .showSnackBar(
          snackBarAnimationStyle: CustomSnackBar.animationStyle,
          CustomSnackBar(
            message: loc.error_feedback_snackbar,
            bottomInset: MediaQuery.viewPaddingOf(context).bottom,
            duration: _snackbarDuration,
            action: SnackBarAction(
              label: loc.error_feedback_action,
              onPressed: () => openForm(eventId: eventId),
            ),
          ),
        )
        .closed
        .then((_) => _isSnackBarVisible = false);
  }

  /// Opens the feedback form and thanks the user after sending.
  ///
  /// - [eventId]: Id of the reported error the feedback belongs to. Leave it out
  ///   for general feedback.
  static Future<void> openForm({SentryId? eventId}) async {
    final navigator = navigatorKey.currentState;
    if (navigator == null || _isFormOpen) return;

    _isFormOpen = true;
    final sent = await navigator.push<bool>(
      adaptiveSheetRoute(
        settings: RouteSettings(
          name: AppRoutes.errorFeedback,
          arguments: {if (eventId != null) 'eventId': eventId.toString()},
        ),
        builder: (_) => ErrorFeedbackView(eventId: eventId),
      ),
    );
    _isFormOpen = false;

    final context = navigatorKey.currentContext;
    if (sent == true && context != null && context.mounted) {
      scaffoldMessengerKey.currentState?.showSnackBar(
        snackBarAnimationStyle: CustomSnackBar.animationStyle,
        CustomSnackBar(
          message: AppLocalizations.of(context).error_feedback_thanks,
          bottomInset: MediaQuery.viewPaddingOf(context).bottom,
        ),
      );
    }
  }

  /// Sends the feedback. Creates a message event when no [eventId] is given.
  /// Returns whether the feedback was captured.
  static Future<bool> sendFeedback({
    required String message,
    SentryId? eventId,
    String? name,
    String? email,
  }) async {
    final targetEventId = eventId ?? await _captureFeedbackEvent(message);
    if (targetEventId == const SentryId.empty()) return false;

    final feedbackId = await Sentry.captureFeedback(
      SentryFeedback(
        message: message,
        name: name ?? 'Anonymous',
        contactEmail: email ?? 'No email provided',
        associatedEventId: targetEventId,
      ),
    );
    return feedbackId != const SentryId.empty();
  }

  static Future<SentryId> _captureFeedbackEvent(String message) {
    final preview = message.replaceAll('\n', ' ').trim();
    final title = preview.length > 40
        ? '${preview.substring(0, 40)}...'
        : preview;

    return Sentry.captureMessage(
      'Feedback: $title',
      withScope: (scope) => scope.fingerprint = [
        DateTime.now().microsecondsSinceEpoch.toString(),
      ],
    );
  }
}
