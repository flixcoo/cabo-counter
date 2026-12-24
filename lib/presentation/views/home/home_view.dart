import 'dart:core';

import 'package:cabo_counter/core/adaptive_page_route.dart';
import 'package:cabo_counter/core/adaptive_sheet_route.dart';
import 'package:cabo_counter/core/app_icons.dart';
import 'package:cabo_counter/core/app_routes.dart';
import 'package:cabo_counter/core/constants.dart';
import 'package:cabo_counter/core/custom_theme.dart';
import 'package:cabo_counter/core/enums.dart';
import 'package:cabo_counter/data/db/database.dart';
import 'package:cabo_counter/data/models/game_session.dart';
import 'package:cabo_counter/data/models/player.dart';
import 'package:cabo_counter/l10n/generated/app_localizations.dart';
import 'package:cabo_counter/presentation/components/placeholders/empty_filter_placeholder.dart';
import 'package:cabo_counter/presentation/components/placeholders/empty_games_placeholder.dart';
import 'package:cabo_counter/presentation/components/widgets/app_icon.dart';
import 'package:cabo_counter/presentation/components/widgets/buttons/animated_icon_button.dart';
import 'package:cabo_counter/presentation/components/widgets/buttons/animated_text_button.dart';
import 'package:cabo_counter/presentation/components/widgets/popups/custom_popup_action.dart';
import 'package:cabo_counter/presentation/components/widgets/sheets/sorting_sheet.dart';
import 'package:cabo_counter/presentation/components/widgets/tiles/game_tile.dart';
import 'package:cabo_counter/presentation/views/home/active_game/active_game_view.dart';
import 'package:cabo_counter/presentation/views/home/create_game/create_game_view.dart';
import 'package:cabo_counter/presentation/views/home/news_view/news_view.dart';
import 'package:cabo_counter/presentation/views/home/settings_view.dart';
import 'package:cabo_counter/services/config_service.dart';
import 'package:cabo_counter/services/popup_service.dart';
import 'package:cabo_counter/services/vibration_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once/once.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Home screen of the app that displays a list of game sessions.
///
/// The [HomeView] is the main entry point for the app's home screen.
/// It displays a list of existing game sessions, allows users to create new games,
/// access settings, and handles user feedback dialogs for app rating and support.
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  bool isLoading = true;

  List<GameSession> skeletonSessions = List.filled(
    10,
    GameSession(
      createdAt: DateTime.now(),
      title: 'Skeleton session',
      players: [
        Player(name: 'Player 1', gameSessionId: '', position: 0),
        Player(name: 'Player 2', gameSessionId: '', position: 1),
        Player(name: 'Player 3', gameSessionId: '', position: 2),
      ],
      pointLimit: 100,
      caboPenalty: 5,
    ),
  );

  late List<GameSession> sessions = skeletonSessions;

  /// The sessions filtered and sorted for display based on the current sorting
  /// options and filters.
  late List<GameSession> displaySessions = skeletonSessions;

  // Sorting & fiilter
  SortOption currentSortOption = ConfigService.getSortingOption();
  SortDirection currentSortDirection = ConfigService.getSortingDirection();
  bool showOnlyActiveGames = ConfigService.getShowActiveGamesOnly();

  @override
  initState() {
    super.initState();
    loadSessions();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      showNewsView(context);
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    sortGames(
      sortOption: currentSortOption,
      sortDirection: currentSortDirection,
    );

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        centerTitle: true,
        leading: AnimatedIconButton(
          onPressed: () {
            Navigator.push(
              context,
              adaptivePageRoute(
                settings: const RouteSettings(name: AppRoutes.settings),
                builder: (context) =>
                    SettingsView(onSessionsUpdated: loadSessions),
              ),
            );
          },
          icon: AppIcons.settings,
        ),
        title: Text(loc.games),
        actions: [sortingButton()],
      ),
      body: SafeArea(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Skeletonizer(
              enabled: isLoading,
              effect: PulseEffect(
                from: Colors.grey[800]!,
                to: Colors.grey[600]!,
                duration: const Duration(milliseconds: 800),
              ),
              enableSwitchAnimation: true,
              switchAnimationConfig: const SwitchAnimationConfig(
                duration: Duration(milliseconds: 300),
                switchInCurve: Curves.linear,
                switchOutCurve: Curves.linear,
                transitionBuilder: AnimatedSwitcher.defaultTransitionBuilder,
                layoutBuilder: AnimatedSwitcher.defaultLayoutBuilder,
              ),
              child: ListView.builder(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom + 80,
                ),
                itemCount:
                    displaySessions.length + (showOnlyActiveGames ? 1 : 0),
                itemBuilder: (context, index) {
                  // Show info about active games filter at the end of the list
                  if (showOnlyActiveGames && index == displaySessions.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 30),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppIcon(
                              AppIcons.visibility_off,
                              color: CustomTheme.white.withAlpha(150),
                              size: 16.0,
                            ),
                            const SizedBox(width: 6.0),
                            Text(
                              loc.only_active_games,
                              style: TextStyle(
                                color: CustomTheme.white.withAlpha(150),
                                fontSize: 12.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  } else {
                    final session = displaySessions[index];
                    return Padding(
                      padding: const EdgeInsets.all(6),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.only(right: 20.0),
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: AppIcon(
                                    AppIcons.delete,
                                    color: CustomTheme.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Dismissible(
                            key: Key(session.id),
                            direction: DismissDirection.endToStart,
                            confirmDismiss: (direction) async {
                              return await showDeleteGamePopup(
                                context,
                                session.title,
                              );
                            },
                            onDismissed: (direction) {
                              setState(() {
                                deleteSession(
                                  session.id,
                                  Provider.of<AppDatabase>(
                                    context,
                                    listen: false,
                                  ),
                                );
                              });
                            },
                            dismissThresholds: const {
                              DismissDirection.endToStart: 0.6,
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: GameTile(
                                session: session,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 16,
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    adaptivePageRoute(
                                      settings: RouteSettings(
                                        name: AppRoutes.game,
                                        arguments: session.routeArguments,
                                      ),
                                      builder: (context) => ActiveGameView(
                                        gameSession: session,
                                        onSessionsUpdated: loadSessions,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                },
              ),
            ),
            if (sessions.isEmpty)
              const EmptyGamesPlaceholder()
            else if (displaySessions.isEmpty)
              EmptyFilterPlaceholder(
                toggleShowOnlyActiveGames: toggleShowOnlyActiveGames,
              ),

            Positioned(
              bottom: MediaQuery.paddingOf(context).bottom + 10,
              child: AnimtedTextButton(
                text: loc.new_game,
                onPressed: () => Navigator.push(
                  context,
                  adaptivePageRoute(
                    settings: const RouteSettings(name: AppRoutes.createGame),
                    builder: (context) => CreateGameView(
                      gameMode: ConfigService.getGameMode(),
                      onSessionsUpdated: loadSessions,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void loadSessions() {
    setState(() {
      isLoading = true;
      sessions = skeletonSessions;
    });

    final db = Provider.of<AppDatabase>(context, listen: false);

    Future.wait([
      db.gameSessionDao.getAllGameSessions(),
      Future.delayed(
        const Duration(
          milliseconds: Constants.MINIMUM_SKELETON_SCREEN_DURATION,
        ),
      ),
    ]).then((results) {
      final loadedSessions = results[0] as List<GameSession>;
      sessions = [...loadedSessions]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (mounted) {
        setState(() {
          displaySessions = [...sessions];
          isLoading = false;
        });
      }
    });
  }

  /// Deletes a game session with the given [gameSessionId] from the local list and the database.
  Future<void> deleteSession(String gameSessionId, AppDatabase db) async {
    sessions = sessions..removeWhere((session) => session.id == gameSessionId);
    sortGames(
      sortOption: currentSortOption,
      sortDirection: currentSortDirection,
    );
    await db.gameSessionDao.deleteGameSession(gameSessionId: gameSessionId);
  }

  /// Shows a confirmation dialog to delete all game sessions.
  /// Returns true if the user confirms the deletion, false otherwise.
  /// [gameTitle] is the title of the game session to be deleted.
  static Future<bool> showDeleteGamePopup(
    BuildContext context,
    String gameTitle,
  ) async {
    final loc = AppLocalizations.of(context);
    return await PopupService.showSelectionPopup<bool>(
          context: context,
          title: loc.delete_game_title,
          message: loc.delete_game_message(gameTitle),
          icon: AppIcons.delete,
          iconColor: CustomTheme.red,
          actions: [
            CustomPopupAction(
              style: CustomPopupActionStyle.primary,
              returnValue: true,
              isDestructive: true,
              label: loc.delete,
            ),
            CustomPopupAction(
              returnValue: false,
              style: CustomPopupActionStyle.secondary,
              label: loc.cancel,
            ),
          ],
        ) ??
        false;
  }

  /// Sorts the game list based on the provided sort option and direction.
  /// Updates the configuration service with the new sorting preferences.
  /// [sortOption] The option to sort by (date or title).
  /// [sortDirection] The direction to sort (ascending or descending).
  void sortGames({
    required SortOption sortOption,
    required SortDirection sortDirection,
  }) {
    displaySessions = showOnlyActiveGames
        ? sessions.where((game) => !game.isGameFinished).toList()
        : List.from(sessions);

    final compare = sortOption == SortOption.date
        ? (a, b) => a.createdAt.compareTo(b.createdAt)
        : (a, b) {
            // Normalize strings for consistent comparison, handling special characters
            String normalize(String s) => s
                .toLowerCase()
                .replaceAll('ä', 'a~')
                .replaceAll('ö', 'o~')
                .replaceAll('ü', 'u~')
                .replaceAll('ß', 'ss~');
            return normalize(a.title).compareTo(normalize(b.title));
          };

    displaySessions.sort(
      sortDirection == SortDirection.ascending
          ? (GameSession a, GameSession b) => compare(a, b)
          : (GameSession a, GameSession b) => compare(b, a),
    );
  }

  /// Sets the current sort direction and updates the game list accordingly.
  /// [direction] The new sort direction to be set.
  void setSortDirection(SortDirection direction) {
    setState(() {
      currentSortDirection = direction;
      sortGames(sortOption: currentSortOption, sortDirection: direction);
      ConfigService.setSortingDirection(direction);
    });
  }

  /// Sets the current sort option and updates the game list accordingly.
  /// [option] The new sort option to be set.
  void setSortOption(SortOption option) {
    setState(() {
      currentSortOption = option;
      sortGames(sortOption: option, sortDirection: currentSortDirection);
      ConfigService.setSortingOption(option);
    });
  }

  /// Toggles the filter to show only active (unfinished) games in the list.
  void toggleShowOnlyActiveGames() {
    setState(() {
      showOnlyActiveGames = !showOnlyActiveGames;
      sortGames(
        sortOption: currentSortOption,
        sortDirection: currentSortDirection,
      );
    });
    ConfigService.setShowActiveGamesOnly(showOnlyActiveGames);
  }

  /// Shows the "What's New" dialog.
  void showNewsView(BuildContext context) {
    Once.runOnEveryNewVersion(
      key: 'whats_new_dialog',
      callback: () {
        Future.delayed(
          const Duration(
            milliseconds:
                Constants.MINIMUM_SKELETON_SCREEN_DURATION +
                Constants.POP_UP_DELAY,
          ),
          () {
            if (!context.mounted) return;
            Navigator.of(context).push(
              adaptiveSheetRoute(
                settings: const RouteSettings(name: AppRoutes.news),
                builder: (context) => const NewsView(),
              ),
            );
          },
        );
      },
    );
  }

  /// The sorting button shown in the navigation bar.
  Widget sortingButton() {
    return AnimatedIconButton(
      onPressed: () {
        VibrationService.selectionClick();
        SortingSheet.show(
          context,
          currentSortOption: currentSortOption,
          currentSortDirection: currentSortDirection,
          showOnlyActiveGames: showOnlyActiveGames,
          onOptionChanged: (newSortingOption) =>
              setSortOption(newSortingOption),
          onDirectionChanged: (newSortingDirection) =>
              setSortDirection(newSortingDirection),
          onFilterChanged: () => toggleShowOnlyActiveGames(),
        );
      },
      icon: AppIcons.sort,
    );
  }
}
