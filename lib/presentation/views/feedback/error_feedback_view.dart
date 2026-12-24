import 'package:cabo_counter/core/custom_theme.dart';
import 'package:cabo_counter/l10n/generated/app_localizations.dart';
import 'package:cabo_counter/presentation/components/widgets/buttons/animated_text_button.dart';
import 'package:cabo_counter/presentation/components/widgets/buttons/haptic_close_button.dart';
import 'package:cabo_counter/presentation/components/widgets/grouped_lists/active_game_list_set.dart';
import 'package:cabo_counter/presentation/components/widgets/grouped_lists/active_game_list_tile.dart';
import 'package:cabo_counter/services/error_feedback_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

class ErrorFeedbackView extends StatefulWidget {
  /// Form for optional user feedback.
  ///
  /// - [eventId]: Id of the reported error the feedback belongs to, or null for
  ///   general feedback.
  const ErrorFeedbackView({super.key, this.eventId});

  final SentryId? eventId;

  @override
  State<ErrorFeedbackView> createState() => _ErrorFeedbackViewState();
}

class _ErrorFeedbackViewState extends State<ErrorFeedbackView> {
  static final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final messageController = TextEditingController();

  final nameFocusNode = FocusNode();
  final mailFocusNode = FocusNode();
  final messageFocusNode = FocusNode();

  bool get isError => widget.eventId != null;

  bool isSending = false;
  bool showEmailError = false;
  bool showSendError = false;

  String get name => nameController.text.trim();
  String get email => emailController.text.trim();
  String get message => messageController.text.trim();

  bool get isEmailValid => email.isEmpty || emailRegex.hasMatch(email);
  bool get canSend => !isSending && message.isNotEmpty;

  @override
  void initState() {
    super.initState();
    nameController.addListener(() => setState(() {}));
    emailController.addListener(() {
      if (isEmailValid) setState(() => showEmailError = false);
    });
    mailFocusNode.addListener(() {
      if (mounted && !mailFocusNode.hasFocus) {
        setState(() => showEmailError = !isEmailValid);
      }
    });
    messageController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    messageController.dispose();
    nameFocusNode.dispose();
    mailFocusNode.dispose();
    messageFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: CustomTheme.backgroundColor,
      appBar: AppBar(
        leading: const HapticCloseButton(),
        title: Text(isError ? loc.error_feedback_title : loc.give_feedback),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Message
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Column(
                spacing: 10,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isError ? loc.error_feedback_message : loc.feedback_message,
                    style: CustomTheme.rowTitle,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: CustomTheme.tileColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: TextField(
                      controller: messageController,
                      minLines: 5,
                      maxLines: 10,
                      maxLength: 2000,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.sentences,
                      focusNode: messageFocusNode,
                      decoration: InputDecoration(
                        counterText: '',
                        border: InputBorder.none,
                        hintText: isError
                            ? loc.error_feedback_message_hint
                            : loc.feedback_message_hint,
                        hintStyle: TextStyle(color: CustomTheme.hintTextColor),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Contact details
            ActiveGameListSet(
              title: loc.error_feedback_contact,
              description: loc.error_feedback_optional,
              content: [
                ActiveGameListTile(
                  title: Text(loc.name),
                  trailing: _buildInlineTextField(
                    textInputAction: TextInputAction.next,
                    focusNode: nameFocusNode,
                    controller: nameController,
                    hint: loc.error_feedback_name_hint,
                    maxLength: 128,
                    keyboardType: TextInputType.name,
                    autofillHints: const [AutofillHints.name],
                  ),
                ),
                ActiveGameListTile(
                  title: Text(loc.error_feedback_email),
                  trailing: _buildInlineTextField(
                    focusNode: mailFocusNode,
                    textInputAction: TextInputAction.done,
                    controller: emailController,
                    hint: loc.error_feedback_email_hint,
                    maxLength: 254,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                  ),
                ),
              ],
            ),

            // Email error
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: showEmailError
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 0, 24, 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          loc.error_feedback_email_invalid,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: CustomTheme.red,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                isError
                    ? loc.error_feedback_description
                    : loc.feedback_description,
                style: const TextStyle(
                  color: CustomTheme.subtitleColor,
                  fontSize: 14,
                ),
              ),
            ),

            const Spacer(),

            // Send error
            if (showSendError)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    loc.error_feedback_send_failed,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: CustomTheme.red,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: AnimtedTextButton(
                text: loc.error_feedback_send,
                onPressed: canSend ? send : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineTextField({
    required TextEditingController controller,
    required String hint,
    required int maxLength,
    required TextInputType keyboardType,
    required List<String> autofillHints,
    FocusNode? focusNode,
    TextInputAction? textInputAction,
  }) {
    return SizedBox(
      height: 30,
      width: 220,
      child: TextField(
        controller: controller,
        maxLength: maxLength,
        textAlign: TextAlign.right,
        focusNode: focusNode,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        autocorrect: false,
        style: const TextStyle(color: CustomTheme.textColor),
        decoration: InputDecoration(
          counterText: '',
          border: InputBorder.none,
          hintText: hint,
          hintStyle: TextStyle(color: CustomTheme.hintTextColor),
        ),
      ),
    );
  }

  Future<void> send() async {
    if (!isEmailValid) {
      setState(() => showEmailError = true);
      mailFocusNode.requestFocus();
      return;
    }

    setState(() {
      isSending = true;
      showSendError = false;
    });
    final wasSent = await ErrorFeedbackService.sendFeedback(
      eventId: widget.eventId,
      message: message,
      name: name.isEmpty ? null : name,
      email: email.isEmpty ? null : email,
    );
    if (!mounted) return;
    if (!wasSent) {
      FocusScope.of(context).unfocus();
      setState(() {
        isSending = false;
        showSendError = true;
      });
      return;
    }
    if (ModalRoute.of(context)?.isCurrent == false) return;
    Navigator.of(context).pop(true);
  }
}
