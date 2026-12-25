import 'package:cabo_counter/core/custom_theme.dart';
import 'package:cabo_counter/presentation/components/widgets/app_icon.dart';
import 'package:cabo_counter/services/vibration_service.dart';
import 'package:material_ui/material_ui.dart';

class PlayerTile extends StatefulWidget {
  const PlayerTile({super.key, required this.name, this.onPressed});

  final String name;
  final VoidCallback? onPressed;

  @override
  State<PlayerTile> createState() => _PlayerTileState();
}

class _PlayerTileState extends State<PlayerTile>
    with SingleTickerProviderStateMixin {
  late AnimationController animationController;
  late Animation<double> scaleAnimation;

  @override
  void initState() {
    super.initState();

    animationController = AnimationController(
      duration: const Duration(milliseconds: 50),
      vsync: this,
    );

    scaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: scaleAnimation,
    child: GestureDetector(
      onTapDown: (_) {
        animationController.forward();
      },
      onTapUp: (_) async {
        await Future.delayed(const Duration(milliseconds: 50));

        if (!mounted) return;
        await animationController.reverse();

        if (!mounted) return;
        VibrationService.selectionClick();
        widget.onPressed!();
      },
      onTapCancel: () {
        animationController.reverse();
      },
      child: Container(
        padding: const EdgeInsets.only(left: 10, right: 5, bottom: 5, top: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8.0),
          color: CustomTheme.tileColor,
        ),
        child: Row(
          spacing: 4,
          children: [
            Text(widget.name),
            AppIcon(Icons.add, size: 18, color: CustomTheme.hintTextColor),
          ],
        ),
      ),
    ),
  );
}
