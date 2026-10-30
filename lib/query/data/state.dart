import 'package:e1547/query/query.dart';

extension QueryPending<T> on QueryState<T> {
  bool get isPending => data == null && (isInitial || isLoading);
}
