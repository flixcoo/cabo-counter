import 'dart:async';
import 'dart:convert';

import 'package:cabo_counter/core/common.dart';
import 'package:cabo_counter/core/enums.dart';
import 'package:cabo_counter/data/db/database.dart';
import 'package:cabo_counter/data/dto/import_result.dart';
import 'package:cabo_counter/data/models/game_session.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';
import 'package:json_schema/json_schema.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

class DataTransferService {
  /// File extension of exported games. The content is JSON.
  static const fileExtension = 'cabo';

  /// Notifies its listeners when a file opened with the app changed the games.
  static final gamesImported = ValueNotifier(0);

  /// Writes the game session list to a JSON file and returns it as string.
  @visibleForTesting
  static Future<String> getGameDataAsJsonFile(BuildContext context) async {
    final db = context.read<AppDatabase>();
    final sessions = await db.gameSessionDao.getAllGameSessions();

    final jsonFile = sessions.map((session) => session.toJson()).toList();
    return json.encode(jsonFile);
  }

  /// Opens the file picker to save the [jsonString] as a `.cabo` file.
  static Future<bool> _exportJsonData(
    String jsonString,
    String fileName,
  ) async {
    try {
      final bytes = Uint8List.fromList(utf8.encode(jsonString));
      await FileSaver.instance.saveAs(
        name: fileName,
        bytes: bytes,
        mimeType: MimeType.other,
        fileExtension: fileExtension,
      );
      return true;
    } catch (e, stack) {
      unawaited(Sentry.captureException(e, stackTrace: stack));
      return false;
    }
  }

  /// Opens the file picker to export all game sessions as a `.cabo` file.
  static Future<bool> exportGameData(BuildContext context) async {
    String jsonString = await getGameDataAsJsonFile(context);
    String fileName = 'cabo_counter';
    return _exportJsonData(jsonString, fileName);
  }

  /// Opens the file picker to save a single game session as a `.cabo` file.
  static Future<bool> exportSingleGameSession(GameSession session) async {
    String jsonString = json.encode(session.toJson());
    String fileName = session.title.toSafeFilename();
    return _exportJsonData(jsonString, fileName);
  }

  /// Opens the file picker to import a `.cabo` file.
  static Future<ImportResult> importJsonFile(BuildContext context) async {
    final db = context.read<AppDatabase>();
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: [fileExtension],
    );

    if (file == null) {
      return ImportResult(status: ImportStatus.canceled);
    }

    return importFromBytes(db, file.readAsBytes());
  }

  /// Whether the file at [path] has a different extension than `.cabo`.
  /// Names without an extension are accepted, as some apps omit it.
  static bool isForeignFile(String path) {
    final name = path.split('/').last.toLowerCase();
    return name.contains('.') && !name.contains('.$fileExtension');
  }

  /// Imports the games from the content of a `.cabo` file.
  /// Game sessions whose IDs already exist locally are not imported but
  /// returned as [ImportResult.duplicates].
  static Future<ImportResult> importFromBytes(
    AppDatabase db,
    FutureOr<Uint8List> bytes,
  ) async {
    try {
      final jsonString = utf8.decode(await bytes);
      final List<GameSession> importedList;

      // Checks if the JSON String is in the gameList format
      if (await validateJsonSchema(jsonString, true)) {
        final jsonData = json.decode(jsonString) as List<dynamic>;
        importedList = jsonData
            .map(
              (jsonItem) =>
                  GameSession.fromJson(jsonItem as Map<String, dynamic>),
            )
            .toList();
      } else if (await validateJsonSchema(jsonString, false)) {
        // Checks if the JSON String is in the single game format
        final jsonData = json.decode(jsonString) as Map<String, dynamic>;
        importedList = [GameSession.fromJson(jsonData)];
      } else {
        return ImportResult(status: ImportStatus.validationError);
      }

      // The schema can't check relations between fields, e.g. whether every
      // round contains a score for every player.
      if (!isValidContent(importedList)) {
        return ImportResult(status: ImportStatus.validationError);
      }

      return await importGameSessionsToDb(db, importedList);
    } on FormatException catch (_) {
      return ImportResult(status: ImportStatus.formatError);
    } on Exception catch (e, stack) {
      unawaited(Sentry.captureException(e, stackTrace: stack));
      return ImportResult(status: ImportStatus.genericError);
    }
  }

  /// Adds all [sessions] to the database whose IDs do not exist locally yet.
  /// Sessions with an already existing ID are skipped. If the local session is
  /// identical, it counts as imported, otherwise it is returned as duplicate.
  @visibleForTesting
  static Future<ImportResult> importGameSessionsToDb(
    AppDatabase db,
    List<GameSession> sessions,
  ) async {
    final localIds = await db.gameSessionDao.getAllGameSessionIds();
    final seenIds = <String>{};
    final newSessions = <GameSession>[];
    final duplicates = <GameSession>[];
    int identicalAmount = 0;

    for (final GameSession session in sessions) {
      if (!seenIds.add(session.id)) continue;
      if (!localIds.contains(session.id)) {
        newSessions.add(session);
        continue;
      }

      // Identical sessions are already imported, so they are not duplicates.
      final localSession = await db.gameSessionDao.getGameSessionById(
        gameSessionId: session.id,
      );
      if (localSession == session) {
        identicalAmount++;
      } else {
        duplicates.add(session);
      }
    }

    await db.gameSessionDao.addGameSessionsAsList(newSessions);

    return ImportResult(
      status: duplicates.isEmpty
          ? ImportStatus.success
          : ImportStatus.duplicatesFound,
      importedAmount: newSessions.length + identicalAmount,
      duplicates: duplicates,
    );
  }

  /// Overwrites the local game sessions with the given [sessions].
  /// Returns `true` if all sessions were replaced successfully.
  static Future<bool> overwriteGameSessionsInDb(
    BuildContext context,
    List<GameSession> sessions,
  ) async {
    final db = context.read<AppDatabase>();
    try {
      await db.gameSessionDao.replaceGameSessions(sessions);
      return true;
    } catch (e, stack) {
      unawaited(Sentry.captureException(e, stackTrace: stack));
      return false;
    }
  }

  /// Checks whether the data of all given [sessions] is consistent.
  /// Returns `false` as soon as one session is invalid.
  /// This covers the following rules:
  /// - The point limit is greater than 0.
  /// - The cabo penalty is not negative.
  /// - Every round contains a score and a score update for every player.
  /// - The cabo and kamikaze player indices of every round reference an
  ///   existing player.
  @visibleForTesting
  static bool isValidContent(List<GameSession> sessions) {
    for (final GameSession session in sessions) {
      final playerCount = session.players.length;
      bool isPlayerIndex(int index) => index >= 0 && index < playerCount;

      if (session.pointLimit != null && session.pointLimit! <= 0) return false;
      if (session.caboPenalty < 0) return false;

      final hasValidRounds = session.roundList.every(
        (round) =>
            round.scores.length == playerCount &&
            round.scoreUpdates.length == playerCount &&
            isPlayerIndex(round.caboPlayerIndex) &&
            (round.kamikazePlayerIndex == null ||
                isPlayerIndex(round.kamikazePlayerIndex!)),
      );
      if (!hasValidRounds) return false;
    }
    return true;
  }

  /// Validates the JSON data against the schema.
  /// This method checks if the provided [jsonString] is valid against the
  /// JSON schema. It takes a boolean [isGameList] to determine
  /// which schema to use (game list or single game).
  static Future<bool> validateJsonSchema(
    String jsonString,
    bool isGameList,
  ) async {
    final String schemaString;

    if (isGameList) {
      schemaString = await rootBundle.loadString(
        'assets/game_list-schema.json',
      );
    } else {
      schemaString = await rootBundle.loadString('assets/game-schema.json');
    }

    try {
      final schema = JsonSchema.create(json.decode(schemaString));
      final jsonData = json.decode(jsonString);
      final result = schema.validate(jsonData);
      return result.isValid;
    } on FormatException catch (_) {
      return false;
    } catch (e, stack) {
      unawaited(Sentry.captureException(e, stackTrace: stack));
      return false;
    }
  }
}
