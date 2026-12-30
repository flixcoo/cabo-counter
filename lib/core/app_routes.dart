abstract final class AppRoutes {
  static const home = '/';

  // Settings
  static const settings = '/settings';
  static const settingsDefaultMode = '/settings/default-mode';

  // Error feedback
  static const errorFeedback = '/feedback';

  // News
  static const news = '/news';

  // About
  static const licenses = '/about/licenses';
  static const licenseDetail = '/about/licenses/{package}';

  // Game creation
  static const createGame = '/games/new';
  static const createGameMode = '/games/new/mode';
  static const rematch = '/games/{id}/rematch';

  // Active game
  static const game = '/games/{id}';
  static const gameEvaluation = '/games/{id}/evaluation';
  static const gameGraph = '/games/{id}/graph';
  static const gamePoints = '/games/{id}/points';
  static const gameRound = '/games/{id}/rounds/{round}';
}
