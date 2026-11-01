import 'package:drift/drift.dart';
import 'package:e1547/files/files.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/history/history.dart';
import 'package:e1547/identity/data/database.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/tag/tag.dart';
import 'package:e1547/task/task.dart';
import 'package:e1547/traits/traits.dart';
import 'package:notified_preferences/notified_preferences.dart';

// ignore: always_use_package_imports
import 'storage.drift.dart';

@DriftDatabase(
  tables: [
    IdentitiesTable,
    TraitsTable,
    HistoriesTable,
    HistoriesIdentitiesTable,
    FollowsTable,
    FollowsIdentitiesTable,
    TasksTable,
    TasksIdentitiesTable,
    QueryStorageTable,
    FileCacheTable,
  ],
)
class AppDatabase extends $AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) {
      return m.createAll().then((_) async {
        await customStatement('''
              CREATE TRIGGER delete_identity_follows
              AFTER DELETE ON identities_table
              BEGIN
                  DELETE FROM follows_table
                  WHERE id IN (SELECT follow FROM follows_identities_table WHERE identity = OLD.id);
              END;
              CREATE TRIGGER delete_identity_histories
              AFTER DELETE ON identities_table
              BEGIN
                  DELETE FROM histories_table
                  WHERE id IN (SELECT history FROM histories_identities_table WHERE identity = OLD.id);
              END;
              CREATE TRIGGER delete_identity_tasks
              AFTER DELETE ON identities_table
              BEGIN
                  DELETE FROM tasks_table
                  WHERE id IN (SELECT task FROM tasks_identities_table WHERE identity = OLD.id);
              END;
            ''');
      });
    },
    onUpgrade: (m, from, to) async {
      if (from < 4) {
        await customStatement('''
              DELETE FROM identities_table
              WHERE type != 'e621';
              ''');
        await m.alterTable(TableMigration(identitiesTable));
        await m.alterTable(
          TableMigration(
            traitsTable,
            newColumns: [traitsTable.userId, traitsTable.perPage],
          ),
        );
      }
      if (from < 5) {
        await m.alterTable(
          TableMigration(
            traitsTable,
            newColumns: [traitsTable.writeHistory, traitsTable.trimHistory],
          ),
        );
      }
      if (from < 6) {
        final existing = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'tasks_table'",
        ).get();
        if (existing.isEmpty) {
          await m.createTable(tasksTable);
          await m.createTable(tasksIdentitiesTable);
          await customStatement('''
                CREATE TRIGGER delete_identity_tasks
                AFTER DELETE ON identities_table
                BEGIN
                    DELETE FROM tasks_table
                    WHERE id IN (SELECT task FROM tasks_identities_table WHERE identity = OLD.id);
                END;
              ''');
        }
      }
      if (from >= 6 && from < 7) {
        await m.addColumn(tasksTable, tasksTable.metadata);
      }
      if (from < 8) {
        await m.createTable(queryStorageTable);
      }
      if (from < 9) {
        await m.createTable(fileCacheTable);
        // createTable does not create indexes, unlike createAll.
        await m.create(fileCacheLookup);
        await m.create(fileCacheTouched);
      }
      if (from < 10) {
        final List<FollowIdentity> links = await select(
          followsIdentitiesTable,
        ).get();
        Set<String> keysOf(int follow, String tags) => links
            .where((e) => e.follow == follow)
            .map((e) => '${e.identity} $tags')
            .toSet();
        final List<Follow> follows = await select(followsTable).get();
        final Set<String> taken = follows
            .expand((e) => keysOf(e.id, e.tags))
            .toSet();
        for (final Follow follow in follows) {
          final String tags = TagMap(follow.tags).toString();
          if (tags == follow.tags) continue;
          final Set<String> keys = keysOf(follow.id, tags);
          if (keys.any(taken.contains)) {
            await (delete(
              followsIdentitiesTable,
            )..where((tbl) => tbl.follow.equals(follow.id))).go();
            await (delete(
              followsTable,
            )..where((tbl) => tbl.id.equals(follow.id))).go();
          } else {
            await (update(followsTable)
                  ..where((tbl) => tbl.id.equals(follow.id)))
                .write(FollowCompanion(tags: Value(tags)));
            taken.addAll(keys);
          }
        }
      }
      if (from < 11) {
        await m.create(historiesVisited);
      }
      if (from < 12) {
        final existing = await customSelect(
          "SELECT name FROM pragma_table_info('follows_identities_table') WHERE name = 'pin'",
        ).get();
        if (existing.isEmpty) {
          await m.addColumn(followsIdentitiesTable, followsIdentitiesTable.pin);
          await pinHomeSearches();
        }
      }
    },
    beforeOpen: (details) => customStatement('PRAGMA foreign_keys = ON'),
  );
}

extension HomeSearches on AppDatabase {
  Future<void> pinHomeSearches() async {
    for (final Traits traits in await select(traitsTable).get()) {
      final String tags = traits.homeTags.trim();
      if (tags.isEmpty) continue;
      final TypedResult? existing =
          (await (select(followsTable).join([
                    innerJoin(
                      followsIdentitiesTable,
                      followsIdentitiesTable.follow.equalsExp(followsTable.id),
                    ),
                  ])..where(
                    followsIdentitiesTable.identity.equals(traits.id) &
                        followsTable.tags.equals(tags),
                  ))
                  .get())
              .firstOrNull;
      if (existing case final existing?) {
        await (update(followsIdentitiesTable)..where(
              (tbl) =>
                  tbl.identity.equals(traits.id) &
                  tbl.follow.equals(existing.readTable(followsTable).id),
            ))
            .write(const FollowIdentityCompanion(pin: Value(0)));
        continue;
      }
      final Follow follow = await into(followsTable).insertReturning(
        FollowCompanion(
          tags: Value(tags),
          title: const Value('Home'),
          type: const Value(FollowType.bookmark),
        ),
      );
      await into(followsIdentitiesTable).insert(
        FollowIdentityCompanion(
          identity: Value(traits.id),
          follow: Value(follow.id),
          pin: const Value(0),
        ),
      );
    }
  }
}

/// Holds various databases for the app.
class AppStorage {
  const AppStorage({
    required this.preferences,
    required this.temporaryFiles,
    required this.queryCache,
    required this.sqlite,
  });

  final SharedPreferences preferences;
  final String temporaryFiles;
  final CachedQuery queryCache;
  final AppDatabase sqlite;

  Future<void> close() async {
    queryCache.deleteCache();
    await sqlite.close();
  }
}
