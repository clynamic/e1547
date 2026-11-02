import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/user/user.dart';

final Expando<QueryLoader<int, PartialUser>> _partialUserLoaders = Expando();

extension UserQuerying on UserClient {
  static const queryDomain = 'users';

  List<Object> get queryKey => dio.identityQueryKey(queryDomain);

  CachedQuery get queryCache => dio.queryCache!;

  QueryBridge<User, int> get userCache =>
      queryCache.bridge(queryKey, fromJson: User.fromJson);

  QueryBridge<PartialUser, int> get partialUserCache => queryCache.bridge([
    ...queryKey,
    'partial',
  ], fromJson: PartialUser.fromJson);

  QueryBridge<PartialUser, String> get partialUserByName => queryCache.bridge(
    [...queryKey, 'partial_name'],
    getId: (user) => user.name.toLowerCase(),
    fromJson: PartialUser.fromJson,
  );

  List<PartialUser> savePartials(Iterable<UserSummary> users) {
    final List<PartialUser> partials = [
      for (final UserSummary user in users)
        if (user is PartialUser)
          user
        else
          PartialUser(
            id: user.id,
            name: user.name,
            avatarId: user.avatarId,
            hasCroppedAvatar: user.hasCroppedAvatar,
          ),
    ];
    partialUserCache.savePage(partials);
    partialUserByName.savePage(partials);
    return partials;
  }

  QueryLoader<int, PartialUser> get partialUserLoader =>
      _partialUserLoaders[this] ??= partialUserCache.loader(
        (ids) async => savePartials(await byIds(ids: ids)),
        limit: maxPageLimit,
      );

  Query<PartialUser> usePartialByName({required String name}) => Query(
    cache: queryCache,
    key: [...queryKey, 'partial_name', name.toLowerCase()],
    queryFn: () async => savePartials([await getByName(name: name)]).single,
    config: partialUserByName.getConfig(),
  );

  Query<List<PartialUser>> useSearch({required String name}) => Query(
    cache: queryCache,
    key: [...queryKey, 'search', name],
    queryFn: () async => savePartials(await search(name: name, limit: 10)),
  );

  Query<PartialUser> usePartial({required int id}) => Query(
    cache: queryCache,
    key: [...queryKey, 'partial', id],
    queryFn: () => partialUserLoader.require(id),
    config: partialUserCache.getConfig(),
  );

  Query<User> useGet({required int id, bool? vendored}) => Query(
    cache: queryCache,
    key: [...queryKey, id],
    queryFn: () async {
      final User user = await get(id: id);
      savePartials([user]);
      return user;
    },
    config: userCache.getConfig(vendored: vendored),
  );

  Query<User> useGetByName({required String name, bool? vendored}) => Query(
    cache: queryCache,
    key: [...queryKey, 'name', name],
    queryFn: () async {
      final user = await getByName(name: name);
      userCache.set(user);
      savePartials([user]);
      return user;
    },
    config: userCache.getConfig(vendored: vendored),
  );
}
