import 'package:e1547/flag/flag.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';

extension FlagQuerying on FlagClient {
  static const queryDomain = 'flags';

  List<Object> get queryKey => dio.identityQueryKey(queryDomain);

  CachedQuery get queryCache => dio.queryCache!;

  Query<List<PostFlag>> useDeletion({required int postId}) => Query(
    cache: queryCache,
    key: [...queryKey, 'deletion', postId],
    queryFn: () => page(
      limit: 1,
      query: {
        'search[type]': 'deletion',
        'search[post_id]': postId,
        'search[is_resolved]': 'false',
      }.toQuery(),
    ),
  );
}
