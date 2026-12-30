import 'dart:async';
import 'dart:io';

import 'package:cabo_counter/core/app_icons.dart';
import 'package:cabo_counter/core/custom_theme.dart';
import 'package:cabo_counter/core/enums.dart';
import 'package:cabo_counter/data/db/database.dart';
import 'package:cabo_counter/data/dto/import_result.dart';
import 'package:cabo_counter/l10n/generated/app_localizations.dart';
import 'package:cabo_counter/presentation/components/widgets/app_icon.dart';
import 'package:cabo_counter/presentation/views/about/about_view.dart';
import 'package:cabo_counter/presentation/views/home/home_view.dart';
import 'package:cabo_counter/services/data_transfer_service.dart';
import 'package:cabo_counter/services/import_feedback_service.dart';
import 'package:cabo_counter/services/vibration_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_with_app/open_with_app.dart';
import 'package:provider/provider.dart';

/// TabBar for navigating between the main menu and about section.
///
/// [CustomNavigationBar] is a [StatefulWidget] that provides a tabbed interface for navigating
/// between the main menu and the about section of the app. It uses a
/// - Home (MainMenuView)
/// - About (AboutView)
///
/// The tab labels are provided via localization.
class CustomNavigationBar extends StatefulWidget {
  const CustomNavigationBar({super.key});

  @override
  State<CustomNavigationBar> createState() => _CustomNavigationBarState();
}

class _CustomNavigationBarState extends State<CustomNavigationBar> {
  int tabIndex = 0;
  late final StreamSubscription<void> fileSubscription;

  @override
  void initState() {
    super.initState();
    final openWithApp = OpenWithApp();
    fileSubscription = openWithApp
        .getFileStream()
        .asyncMap(importOpenedFile)
        .listen(null);
    unawaited(openWithApp.getInitialFile().then(importOpenedFile));
  }

  @override
  void dispose() {
    unawaited(fileSubscription.cancel());
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(precacheImage(AboutView.logo, context));
  }

  /// Imports the games of a file which was opened with the app.
  Future<void> importOpenedFile(String? path) async {
    if (path == null || !mounted) return;

    // Android also opens other unknown file types
    final result = DataTransferService.isForeignFile(path)
        ? ImportResult(status: ImportStatus.validationError)
        : await DataTransferService.importFromBytes(
            context.read<AppDatabase>(),
            File(path).readAsBytes(),
          );
    if (result.importedAmount > 0) DataTransferService.gamesImported.value++;

    if (!mounted) return;
    await ImportFeedbackService.show(
      context,
      result,
      onSessionsUpdated: () => DataTransferService.gamesImported.value++,
      onBeforeOverwrite: () =>
          Navigator.of(context).popUntil((route) => route.isFirst),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: CustomTheme.backgroundColor,
      resizeToAvoidBottomInset: false,
      body: tabIndex == 0 ? const HomeView() : const AboutView(),
      bottomNavigationBar: BottomNavigationBar(
        elevation: 5,
        selectedFontSize: 14,
        unselectedFontSize: 14,
        fixedColor: CustomTheme.primaryColor,
        backgroundColor: CustomTheme.navBarBackgroundColor,
        enableFeedback: false,
        currentIndex: tabIndex,
        onTap: (int newIndex) {
          VibrationService.selectionClick();
          setState(() => tabIndex = newIndex);
        },
        items: [
          BottomNavigationBarItem(
            icon: AppIcon(AppIcons.home, size: 24),
            label: loc.home,
          ),
          BottomNavigationBarItem(
            icon: AppIcon(AppIcons.info, size: 24),
            label: loc.about,
          ),
        ],
      ),
    );
  }
}
