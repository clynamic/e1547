import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class PostLoadingPage extends StatelessWidget {
  const PostLoadingPage(this.id, {super.key});

  final int id;

  @override
  Widget build(BuildContext context) {
    final client = context.watch<Client>();
    final Query<Post> query = client.posts.useGet(id: id);
    final Widget page = QueryBuilder(
      query: query,
      builder: (context, state) => switch (state.data) {
        final Post post => PostDetail(post: post),
        null when state.isError => PostLoadFailure(
          id: id,
          error: state.error,
          onRetry: query.invalidate,
        ),
        null => SkeletonPage(
          child: PostDetail(
            post: const PostGhost(),
            summary: client.posts.partialPostCache.get(id),
          ),
        ),
      },
    );
    if (context.watch<PostFilter?>() != null) {
      return NavBarCovered(child: page);
    }
    return NavBarCovered(
      child: FilterControllerProvider(
        create: (_) => PostFilter(client),
        keys: (_) => [client],
        child: page,
      ),
    );
  }
}

void pushPostLoadingPage(BuildContext context, int id) {
  final filter = context.read<PostFilter?>();
  Navigator.of(context).push(
    DismissRoute<void>(
      builder: (context) => PostRouteScope(
        params: null,
        filter: filter,
        child: PostLoadingPage(id),
      ),
    ),
  );
}
