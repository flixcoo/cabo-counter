import 'dart:convert';

import 'package:cabo_counter/core/enums.dart';
import 'package:cabo_counter/data/db/database.dart';
import 'package:cabo_counter/data/models/game_session.dart';
import 'package:cabo_counter/data/models/player.dart';
import 'package:cabo_counter/data/models/round.dart';
import 'package:cabo_counter/services/data_transfer_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameSession gameSession1;
  late GameSession gameSession2;
  late GameSession gameSession3;
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        // Recommended for widget tests to avoid test errors.
        closeStreamsSynchronously: true,
      ),
    );
    gameSession1 = GameSession(
      id: 'test-game-id-1',
      createdAt: DateTime.now(),
      title: 'Test Game',
      players: [
        Player(gameSessionId: 'test-game-id-1', name: 'player1', position: 0),
        Player(gameSessionId: 'test-game-id-1', name: 'player2', position: 1),
      ],
      pointLimit: 100,
      caboPenalty: 5,
    );

    gameSession2 = GameSession(
      id: 'test-game-id-2',
      createdAt: DateTime.now(),
      title: 'Test Game 2',
      players: [
        Player(
          gameSessionId: 'test-game-id',
          name: 'player3',
          position: 0,
          totalScore: 7,
        ),
        Player(
          gameSessionId: 'test-game-id',
          name: 'player4',
          position: 1,
          totalScore: 5,
        ),
      ],
      pointLimit: 100,
      caboPenalty: 5,
      roundList: [
        Round(
          gameSessionId: 'test-game-id',
          caboPlayerIndex: 0,
          scores: [2, 5],
          scoreUpdates: [0, 5],
        ),
        Round(
          gameSessionId: 'test-game-id',
          caboPlayerIndex: 1,
          scores: [7, 6],
          scoreUpdates: [7, 0],
        ),
      ],
      isGameFinished: true,
    );

    gameSession3 = GameSession(
      id: 'test-game-id-2',
      createdAt: DateTime.now(),
      title: 'Test Game 2',
      players: [
        Player(
          gameSessionId: 'test-game-id',
          name: 'player3',
          position: 0,
          totalScore: 5,
        ),
        Player(
          gameSessionId: 'test-game-id',
          name: 'player4',
          position: 1,
          totalScore: 5,
        ),
        Player(
          gameSessionId: 'test-game-id',
          name: 'player5',
          position: 2,
          totalScore: 5,
        ),
      ],
      roundList: [
        Round(
          gameSessionId: 'test-game-id',
          caboPlayerIndex: 0,
          kamikazePlayerIndex: 0,
          scores: [0, 0, 0],
          scoreUpdates: [0, 50, 50],
        ),
      ],
      pointLimit: 100,
      caboPenalty: 5,
      isGameFinished: true,
    );
  });
  tearDown(() async {
    await database.close();
  });

  group('DataTransferService Tests', () {
    test('Detects foreign files by their name', () {
      for (final name in ['game.cabo', 'Game.CABO', 'a.b.cabo.bin', 'msf:42']) {
        expect(DataTransferService.isForeignFile('/a.b/$name'), isFalse);
      }
      for (final name in ['firmware.bin', 'cabo.zip']) {
        expect(DataTransferService.isForeignFile('/a.cabo/$name'), isTrue);
      }
    });

    test('Validate single GameSession', () async {
      var jsonString = json.encode(gameSession1.toJson());
      var result = await DataTransferService.validateJsonSchema(
        jsonString,
        false,
      );
      expect(result, isTrue);

      jsonString = json.encode(gameSession2.toJson());
      result = await DataTransferService.validateJsonSchema(jsonString, false);
      expect(result, isTrue);

      jsonString = json.encode(gameSession3.toJson());
      result = await DataTransferService.validateJsonSchema(jsonString, false);
      expect(result, isTrue);
    });

    test('Validate GameSession List', () async {
      final jsonString = [
        gameSession1,
        gameSession2,
        gameSession3,
      ].map((session) => session.toJson()).toList();

      var jsonFile = json.encode(jsonString);
      var result = await DataTransferService.validateJsonSchema(jsonFile, true);
      expect(result, isTrue);
    });

    test('Rejects malformed json', () async {
      // Corrupt the 2nd player
      final gameMap = json.decode(
        json.encode(gameSession2.toJson()),
      ) as Map<String, dynamic>;
      (gameMap['players'] as List)[1] = {'name': 'incomplete'};
      var result = await DataTransferService.validateJsonSchema(
        json.encode(gameMap),
        false,
      );
      expect(result, isFalse);

      // Corrupt the 2n round's scores with a non-integer entry.
      final roundMap = json.decode(
        json.encode(gameSession2.toJson()),
      ) as Map<String, dynamic>;
      final rounds = roundMap['roundList'] as List;
      final secondRound = rounds[1] as Map<String, dynamic>;
      (secondRound['scores'] as List)[1] = 'not-an-int';
      result = await DataTransferService.validateJsonSchema(
        json.encode(roundMap),
        false,
      );
      expect(result, isFalse);
    });

    test('Accepts consistent game sessions', () {
      final result = DataTransferService.isValidContent([
        gameSession1,
        gameSession2,
        gameSession3,
      ]);
      expect(result, isTrue);
    });

    test('Rejects inconsistent game sessions', () {
      // Round with more scores than players
      final gameMap = gameSession2.toJson();
      final roundList = gameMap['roundList'] as List;
      roundList[0] = {
        ...roundList[0] as Map<String, dynamic>,
        'scores': [2, 5, 5],
        'scoreUpdates': [0, 5, 5],
      };
      var session = GameSession.fromJson(gameMap);
      expect(DataTransferService.isValidContent([session]), isFalse);

      // Kamikaze player index out of range
      final kamikazeMap = gameSession3.toJson();
      (kamikazeMap['roundList'] as List)[0] = {
        ...(kamikazeMap['roundList'] as List)[0] as Map<String, dynamic>,
        'kamikazePlayerIndex': 3,
      };
      session = GameSession.fromJson(kamikazeMap);
      expect(DataTransferService.isValidContent([session]), isFalse);

      // Negative cabo penalty
      final penaltyMap = gameSession1.toJson()..['caboPenalty'] = -5;
      session = GameSession.fromJson(penaltyMap);
      expect(DataTransferService.isValidContent([session]), isFalse);

      // One invalid session invalidates the whole list
      expect(
        DataTransferService.isValidContent([gameSession1, session]),
        isFalse,
      );
    });

    test('Imports all games if no duplicates exist', () async {
      final result = await DataTransferService.importGameSessionsToDb(
        database,
        [gameSession1, gameSession2],
      );

      expect(result.status, ImportStatus.success);
      expect(result.importedAmount, 2);
      expect(result.duplicates, isEmpty);
      expect(await database.gameSessionDao.getAllGameSessionIds(), {
        gameSession1.id,
        gameSession2.id,
      });
    });

    test('Treats identical games as imported instead of duplicates', () async {
      await database.gameSessionDao.addGameSession(gameSession2);

      // Simulates an export of the local game and a re-import of the file.
      final localGame = await database.gameSessionDao.getGameSessionById(
        gameSessionId: gameSession2.id,
      );
      final exportedGame = GameSession.fromJson(
        json.decode(json.encode(localGame!.toJson())),
      );

      final result = await DataTransferService.importGameSessionsToDb(
        database,
        [gameSession1, exportedGame],
      );

      expect(result.status, ImportStatus.success);
      expect(result.importedAmount, 2);
      expect(result.duplicates, isEmpty);
      expect(await database.gameSessionDao.getAllGameSessionIds(), {
        gameSession1.id,
        gameSession2.id,
      });
    });

    test('Ignores fractions of a second when comparing games', () async {
      // The database stores createdAt in whole seconds, while the in-memory
      // session (as used by the single game export) keeps the fraction.
      await database.gameSessionDao.addGameSession(gameSession1);

      final result = await DataTransferService.importGameSessionsToDb(
        database,
        [gameSession1],
      );

      expect(result.status, ImportStatus.success);
      expect(result.importedAmount, 1);
      expect(result.duplicates, isEmpty);
    });

    test('Skips games whose ID already exists locally', () async {
      await database.gameSessionDao.addGameSession(gameSession2);

      final result = await DataTransferService.importGameSessionsToDb(
        database,
        [gameSession1, gameSession3],
      );

      expect(result.status, ImportStatus.duplicatesFound);
      expect(result.importedAmount, 1);
      expect(result.duplicates.map((s) => s.id), [gameSession3.id]);

      // The local game is left untouched.
      final localGame = await database.gameSessionDao.getGameSessionById(
        gameSessionId: gameSession2.id,
      );
      expect(localGame!.players.length, gameSession2.players.length);
      expect(await database.gameSessionDao.getAllGameSessionIds(), {
        gameSession1.id,
        gameSession2.id,
      });
    });

    test('Overwrites local games with duplicates', () async {
      await database.gameSessionDao.addGameSession(gameSession2);

      final result = await DataTransferService.importGameSessionsToDb(
        database,
        [gameSession3],
      );
      expect(result.importedAmount, 0);

      await database.gameSessionDao.replaceGameSessions(result.duplicates);

      final localGame = await database.gameSessionDao.getGameSessionById(
        gameSessionId: gameSession2.id,
      );
      expect(localGame!.players.length, gameSession3.players.length);
      expect(localGame.roundList.length, gameSession3.roundList.length);
      expect(await database.gameSessionDao.getAllGameSessionIds(), {
        gameSession2.id,
      });
    });
  });
}
