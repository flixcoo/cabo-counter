import 'package:cabo_counter/core/custom_theme.dart';
import 'package:material_ui/material_ui.dart';

class CustomSnackBar extends SnackBar {
  /// A simple floating [SnackBar] that fades in and out. It can be dismissed by
  /// tapping on its content or by swiping it down.
  ///
  /// - [message]: The message to be displayed
  /// - [bottomInset]: The padding from the bottom.
  /// - [action]: Optional snackbar action.
  CustomSnackBar({
    super.key,
    required String message,
    required double bottomInset,
    SnackBarAction? action,
    super.duration,
  }) : super(
         behavior: SnackBarBehavior.floating,
         backgroundColor: Colors.transparent,
         elevation: 0,
         clipBehavior: Clip.none,
         padding: EdgeInsets.zero,
         margin: EdgeInsets.fromLTRB(15, 5 + bottomInset, 15, 10),
         persist: false,
         content: _SnackBarCard(message: message, action: action),
       );

  static const animationStyle = AnimationStyle(
    duration: Duration(milliseconds: 250),
    reverseDuration: Duration(milliseconds: 250),
  );

  static final _fade = CurveTween(curve: Curves.easeInOut);

  @override
  SnackBar withAnimation(Animation<double> newAnimation, {Key? fallbackKey}) {
    return SnackBar(
      key: key ?? fallbackKey,
      behavior: behavior,
      backgroundColor: backgroundColor,
      elevation: elevation,
      clipBehavior: clipBehavior,
      padding: padding,
      margin: margin,
      duration: duration,
      persist: persist,
      animation: kAlwaysCompleteAnimation,
      content: FadeTransition(
        opacity: newAnimation.drive(_fade),
        child: content,
      ),
    );
  }
}

class _SnackBarCard extends StatelessWidget {
  const _SnackBarCard({required this.message, this.action});

  final String message;
  final SnackBarAction? action;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () =>
          ScaffoldMessenger.of(context)
              .hideCurrentSnackBar(reason: SnackBarClosedReason.dismiss),
      child: Material(
        color: CustomTheme.snackBarTheme.backgroundColor,
        shape: CustomTheme.snackBarTheme.shape,
        elevation: 6,
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: action == null ? 14 : 6,
            horizontal: 16,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  message,
                  style: CustomTheme.snackBarTheme.contentTextStyle,
                ),
              ),
              if (action != null) ...[const SizedBox(width: 12), action!],
            ],
          ),
        ),
      ),
    );
  }
}
