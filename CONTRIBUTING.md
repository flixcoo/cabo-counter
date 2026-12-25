# Contributing

Thank you for your interest in contributing to Cabo Counter. To ensure good code quality, a clean workflow and an overall good experience for everyone participating in expanding this project, here are some guidelines everyone must accept and follow.

## Code of Conduct

Everyone taking part in this project is expected to follow our [Code of Conduct](CODE_OF_CONDUCT.md).

## Issues

- Use the provided issue templates (Bug, Feature, Enhancement, Other).
- Search for existing issues before opening a new one.
- Keep the title clear and concise. Describe the problem or request, not the solution.
- Include your OS and app version when reporting bugs.

## Branch Guidelines

Branch names follow the pattern `<type>/<issue-no>-<short-description>`:

```
feature/123-new-thing
```

- **type**: matches the issue's type:
  - `bug`: defects in existing functionality
  - `dependencies`: dependency updates
  - `documentation`: READMEs, code comments, guides
  - `enhancement`: improvements to existing features
  - `feature`: new functionality
  - `hotfix`: urgent fixes for production
  - `refactoring`: refactoring without new functionality
  - `setup`: project configuration, tooling, infrastructure
  - `testing`: tests
- **issue-no** (optional): the issue number; the branch is then linked to the issue automatically
- **short-description**: lowercase ASCII letters (a-z), digits and hyphens

## Code Style

We follow [Effective Dart](https://dart.dev/effective-dart) and the
[Flutter style guide](https://github.com/flutter/flutter/blob/main/docs/contributing/Style-guide-for-Flutter-repo.md).

Lint rules are defined in `analysis_options.yaml`. Format code with `dart format`
and make sure `flutter analyze` reports no issues.

### Project-specific rules

These are the conventions that differ from a typical Flutter project.

**UI**

- Never use `Icons`, `SFIcons` or the `Icon` widget directly. Define the icon in `AppIcons` with an SF Symbol for iOS and a Material icon for all other platforms, and display it with the `AppIcon` widget:

  ```dart
  // lib/core/app_icons.dart
  static IconData get settings =>
      Platform.isIOS ? SFIcons.sf_gear : Icons.settings;

  // Usage
  AppIcon(AppIcons.settings, size: 24)
  ```

- Use `adaptivePageRoute` or `adaptiveSheetRoute` instead of `MaterialPageRoute` or `CupertinoPageRoute`.
  Always pass `RouteSettings` with a name from `AppRoutes`, as it shows up in error reports.
- Use `CustomPopup` instead of `showDialog` or `AlertDialog`.
- Use the colors from `CustomTheme` instead of hardcoded values.
- Use `VibrationService` instead of `HapticFeedback`, so the user's vibration setting is respected.

**Data & state**

- Access the database only through DAOs.
- Change a running game only through `GameSessionController`. It queues the database writes so they cannot interfere with each other.
- For schema changes, increase `schemaVersion` in `AppDatabase`, add a migration file to `lib/data/db/migrations/` and
  register it in `database_migration.dart`.
- Read and write the user settings only through `ConfigService`, not through `SharedPreferences`.

**Error reporting**

- Report unexpected errors with `Sentry.captureException`, including the stack trace.
- Never send user-entered data such as game titles or player names. This also applies to route arguments, use `routeArguments` of the game session instead.

**Translations**

Never hardcode visible texts. Add them to both `app_de.arb` and `app_en.arb` in `lib/l10n/arb/`.

## Commit Guidelines

We follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/):

```
<type>[optional scope][!]: <description>

[optional body]

[optional footer(s)]
```

- **type** (required):
  - `feat`: new feature
  - `fix`: bug fix
  - `docs`: documentation only
  - `style`: formatting, no code change
  - `refactor`: code change that neither fixes a bug nor adds a feature
  - `perf`: performance improvement
  - `test`: adding or updating tests
  - `build`: build system or dependencies
  - `ci`: CI configuration
  - `chore`: other maintenance
  - `revert`: reverts a previous commit
- **scope** (optional): the affected area in parentheses, e.g. `feat(round view): …`
- **`!`** (optional): marks a breaking change, e.g. `feat(api)!: …`
- **description**: short summary in the imperative mood, no period at the end
- **body** (optional): more context, separated by a blank line
- **footer** (optional): `token: value` lines, e.g. `Refs: #693`, or `BREAKING CHANGE: <description>`

Examples:

- `feat(round view): add option to edit a finished round`
- `fix(scoring): correct point calculation for kamikaze rounds`
- `refactor(game session)!: change structure of exported game data`

## Git hooks

The `.githooks` directory contains hooks that check and apply these guidelines locally:

- `commit-msg`: checks the commit message format
- `prepare-commit-msg`: adds `Refs: #<issue>` to the commit footer, based on the branch name
- `pre-push`: checks the branch name when pushing a new branch

To enable the hooks, point git to this directory once per clone:

```
git config core.hooksPath .githooks
```


## Pull Requests

- Every PR must reference a related issue (`Closes #<issue-no>`).
- One feature or fix per PR. Keep changes focused.
- Fill out the PR template completely, including a description of *why* the change is needed.
- Add screenshots or GIFs for any UI changes.

## Repository Structure

```
lib/
├── core/             # App-wide basics: constants, enums, icons, routes, theme
├── data/
│   ├── dao/          # Database access (queries per entity)
│   ├── db/           # Drift database, table definitions and migrations
│   ├── dto/          # Data transfer objects
│   └── models/       # Domain models
├── l10n/             # Translations (.arb files) and generated localizations
├── presentation/
│   ├── components/   # Reusable UI components (buttons, tiles, popups, sheets, ...)
│   ├── controllers/  # State management
│   └── views/        # Screens, grouped by feature & navigation flow
├── services/         # Encapsulated logic for specific tasks (e.g. data transfer, local preferences)
└── main.dart
test/
├── database/         # DAO and database tests
├── services/         # Service tests
└── unit/             # Tests for models, controllers and calculations
assets/               # App logo and JSON schemas for importing games
artefacts/            # Images used in the README
```

Generated code must not be edited by hand:

- `*.g.dart`: `dart run build_runner build`
- `lib/l10n/generated/`: `flutter gen-l10n`
- `oss_licenses.dart`: generated by the push pipeline with `dart_pubspec_licenses`
