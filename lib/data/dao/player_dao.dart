import 'package:cabo_counter/data/db/database.dart';
import 'package:cabo_counter/data/db/tables/player_table.dart';
import 'package:cabo_counter/data/models/player.dart';
import 'package:drift/drift.dart';

part 'player_dao.g.dart';

@DriftAccessor(tables: [PlayerTable])
class PlayerDao extends DatabaseAccessor<AppDatabase> with _$PlayerDaoMixin {
  PlayerDao(super.db);

  /* Create */

  /// Inserts a new player into the database.
  Future<void> addPlayerAsList({
    required String gameId,
    required List<Player> players,
  }) async {
    await batch((batch) {
      for (int i = 0; i < players.length; i++) {
        batch.insert(
          playerTable,
          PlayerTableCompanion.insert(
            id: players[i].id,
            gameSessionId: gameId,
            name: players[i].name,
            position: players[i].position,
            totalScore: players[i].totalScore,
          ),
        );
      }
    });
  }

  /* Read */

  /// Retrieves all players from a game by gameSessionId
  Future<List<Player>> getPlayersByGameSessionId({
    required String gameSessionId,
  }) async {
    final query = select(playerTable)
      ..where((tbl) => tbl.gameSessionId.equals(gameSessionId));
    final playerResults = await query.get();

    return playerResults
        .map(
          (row) => Player(
            id: row.id,
            gameSessionId: row.gameSessionId,
            name: row.name,
            position: row.position,
            totalScore: row.totalScore,
          ),
        )
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
  }

  /// Retrieves a players position by its id
  Future<int> getPositionByPlayerId(String playerId) async {
    final query = select(playerTable)..where((tbl) => tbl.id.equals(playerId));
    final result = await query.getSingle();

    return result.position;
  }

  /* Update */

  /// Updates the total scores of multiple players in a batch operation.
  Future<void> updatePlayerScores({required List<Player> players}) async {
    await batch((batch) {
      for (int i = 0; i < players.length; i++) {
        final player = players[i];
        final updatedScore = players[i].totalScore;
        batch.update(
          playerTable,
          PlayerTableCompanion(totalScore: Value(updatedScore)),
          where: (tbl) => tbl.id.equals(player.id),
        );
      }
    });
  }
}
