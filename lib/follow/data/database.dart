import 'dart:math';

import 'package:drift/drift.dart';
import 'package:e1547/follow/follow.dart';
import 'package:e1547/identity/data/database.dart';
import 'package:e1547/shared/shared.dart';

@UseRowClass(Follow, generateInsertable: true)
class FollowsTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get tags => text()();
  TextColumn get title => text().nullable()();
  TextColumn get alias => text().nullable()();
  TextColumn get type => textEnum<FollowType>()();
  IntColumn get latest => integer().nullable()();
  IntColumn get unseen => integer().nullable()();
  TextColumn get thumbnail => text().nullable()();
  DateTimeColumn get updated => dateTime().nullable()();
}

@DataClassName('FollowIdentity')
class FollowsIdentitiesTable extends Table {
  IntColumn get identity => integer().references(
    IdentitiesTable,
    #id,
    onDelete: KeyAction.noAction,
    onUpdate: KeyAction.noAction,
  )();
  IntColumn get follow => integer().references(
    FollowsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  IntColumn get pin => integer().nullable()();

  @override
  Set<Column> get primaryKey => {identity, follow};
}

@DriftAccessor(tables: [FollowsTable, FollowsIdentitiesTable, IdentitiesTable])
class FollowRepository extends DatabaseAccessor<GeneratedDatabase>
    with $FollowRepositoryMixin {
  FollowRepository({required GeneratedDatabase database}) : super(database);

  StreamFuture<Follow> get(int id) => (select(
    followsTable,
  )..where((tbl) => tbl.id.equals(id))).watchSingle().future;

  StreamFuture<Follow?> getByTags(String tags, int identity) =>
      (select(followsTable)
            ..where((tbl) => _identityQuery(tbl, identity))
            ..where(
              (tbl) => tbl.tags.regexp(
                '^${RegExp.escape(tags)}\$',
                caseSensitive: false,
              ),
            ))
          .watchSingleOrNull()
          .future;

  Expression<bool> _identityQuery($FollowsTableTable tbl, int? identity) {
    if (identity == null) return const Constant(true);
    return existsQuery(
      select(followsIdentitiesTable)..where(
        (link) =>
            link.identity.equals(identity) & link.follow.equalsExp(tbl.id),
      ),
    );
  }

  SimpleSelectStatement<FollowsTable, Follow> _querySelect({
    int? limit,
    int? offset,
    int? identity,
    String? tagRegex,
    String? titleRegex,
    List<FollowType>? types,
    bool? hasUnseen,
  }) {
    final selectable = select(followsTable)
      ..orderBy([
        (t) => OrderingTerm(expression: t.latest, mode: OrderingMode.desc),
        (t) => OrderingTerm(
          expression: coalesce([t.title, t.tags]),
          mode: OrderingMode.desc,
        ),
      ])
      ..where((tbl) => _identityQuery(tbl, identity));
    if (tagRegex != null) {
      selectable.where(
        (tbl) => tbl.tags.regexp(tagRegex, caseSensitive: false),
      );
    }
    if (titleRegex != null) {
      selectable.where(
        (tbl) => tbl.title.regexp(titleRegex, caseSensitive: false),
      );
    }
    if (types != null) {
      selectable.where((tbl) => tbl.type.isIn(types.map((e) => e.name)));
    }
    if (hasUnseen ?? false) {
      selectable.where((tbl) => tbl.unseen.isBiggerThanValue(0));
    }
    assert(
      offset == null || limit != null,
      'Cannot specify offset without limit!',
    );
    if (limit != null) {
      selectable.limit(limit, offset: offset);
    }
    return selectable;
  }

  StreamFuture<List<Follow>> page({
    int? page,
    int? limit,
    int? identity,
    String? tagRegex,
    String? titleRegex,
    List<FollowType>? types,
    bool? hasUnseen,
  }) {
    page ??= 1;
    limit ??= 80;
    int offset = (max(1, page) - 1) * limit;
    return _querySelect(
      limit: limit,
      offset: offset,
      identity: identity,
      tagRegex: tagRegex,
      titleRegex: titleRegex,
      types: types,
      hasUnseen: hasUnseen,
    ).watch().future;
  }

  StreamFuture<List<Follow>> all({
    int? limit,
    int? identity,
    String? tagRegex,
    String? titleRegex,
    List<FollowType>? types,
    bool? hasUnseen,
  }) => _querySelect(
    limit: limit,
    identity: identity,
    tagRegex: tagRegex,
    titleRegex: titleRegex,
    types: types,
    hasUnseen: hasUnseen,
  ).watch().future;

  StreamFuture<int> length({int? identity}) {
    final Expression<int> count = followsTable.id.count();
    final Expression<bool> identified = _identityQuery(followsTable, identity);

    return (selectOnly(followsTable)
          ..where(identified)
          ..addColumns([count]))
        .map((row) => row.read(count)!)
        .watchSingle()
        .future;
  }

  StreamFuture<List<Follow>> outdated({
    required Duration minAge,
    List<FollowType>? types,
    int? identity,
  }) =>
      (_querySelect(types: types, identity: identity)..where(
            (tbl) =>
                (tbl.updated.isSmallerThanValue(
                  DateTime.now().subtract(minAge),
                )) |
                tbl.updated.isNull(),
          ))
          .watch()
          .future;

  StreamFuture<List<Follow>> fresh({List<FollowType>? types, int? identity}) =>
      (_querySelect(
        types: types,
        identity: identity,
      )..where((tbl) => tbl.updated.isNull())).watch().future;

  Future<void> add(FollowRequest item, int identity) => transaction(() async {
    Follow follow;
    Follow? existing = await _querySelect(
      identity: identity,
      tagRegex: r'^' + RegExp.escape(item.tags) + r'$',
    ).getSingleOrNull();
    if (existing != null) {
      follow = existing.copyWith(
        title: item.title,
        alias: item.alias,
        type: item.type,
      );
      await replace(follow);
    } else {
      follow = await into(followsTable).insertReturning(
        FollowCompanion(
          tags: Value(item.tags),
          title: Value(item.title),
          alias: Value(item.alias),
          type: Value(item.type),
        ),
        mode: InsertMode.insertOrIgnore,
      );
      await into(followsIdentitiesTable).insert(
        FollowIdentityCompanion(
          identity: Value(identity),
          follow: Value(follow.id),
        ),
      );
    }
  });

  Future<void> markAllSeen({List<int>? ids, int? identity}) =>
      (update(followsTable)
            ..where((tbl) => _identityQuery(tbl, identity))
            ..where((tbl) => Variable(ids).isNull() | tbl.id.isIn(ids ?? []))
            ..where((tbl) => (tbl.unseen.isBiggerThanValue(0))))
          .write(const FollowCompanion(unseen: Value(0)));

  StreamFuture<List<int>> pins(int identity) =>
      ((select(followsIdentitiesTable)
                ..where(
                  (tbl) => tbl.identity.equals(identity) & tbl.pin.isNotNull(),
                )
                ..orderBy([(tbl) => OrderingTerm(expression: tbl.pin)]))
              .map((row) => row.follow))
          .watch()
          .future;

  Future<void> pin(int follow, int identity, bool pinned) =>
      transaction(() async {
        int? position;
        if (pinned) {
          final Expression<int> top = followsIdentitiesTable.pin.max();
          final int? last =
              await (selectOnly(followsIdentitiesTable)
                    ..addColumns([top])
                    ..where(followsIdentitiesTable.identity.equals(identity)))
                  .map((row) => row.read(top))
                  .getSingle();
          position = (last ?? -1) + 1;
        }
        await (update(followsIdentitiesTable)..where(
              (tbl) =>
                  tbl.identity.equals(identity) & tbl.follow.equals(follow),
            ))
            .write(FollowIdentityCompanion(pin: Value(position)));
      });

  Future<void> replace(Follow item) => ((update(
    followsTable,
  ))..where((tbl) => tbl.id.equals(item.id))).write(item.toInsertable());

  Future<void> remove(int id) =>
      (delete(followsTable)..where((tbl) => tbl.id.equals(id))).go();
}
