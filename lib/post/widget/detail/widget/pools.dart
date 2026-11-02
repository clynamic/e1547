import 'dart:math';

import 'package:e1547/client/client.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

String poolPositionWords(Pool pool, int postId) {
  final int index = pool.postIds.indexOf(postId);
  if (index < 0) return poolCountWords(pool);
  return 'page ${index + 1} of ${pool.postIds.length}';
}

String poolPlaceWords(Pool pool, int postId) =>
    '${poolKindWords(pool.category)} · ${poolPositionWords(pool, postId)}';

class PostPoolsSection extends StatelessWidget {
  const PostPoolsSection({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final List<int> pools = post.pools ?? const [];
    if (pools.isEmpty) return const SizedBox.shrink();
    return QueryBuilder(
      query: context.watch<Client>().pools.useGet(id: pools.first),
      builder: (context, state) => PostDetailSection(
        section: PostSection.pools,
        label: 'Pools',
        count: pools.length,
        summary: state.data == null
            ? '#${pools.first}'
            : '${poolName(state.data!)} · '
                  '${poolPositionWords(state.data!, post.id)}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final (int index, int id) in pools.indexed)
              if (index == 0)
                PostPoolEntry(post: post, id: id)
              else
                PostSectionBorder(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: PostPoolEntry(post: post, id: id),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class PostPoolEntry extends StatelessWidget {
  const PostPoolEntry({super.key, required this.post, required this.id});

  final Post post;
  final int id;

  static const int strip = 5;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    final Color dim = dimTextColor(context);
    return QueryBuilder(
      query: client.pools.useGet(id: id),
      builder: (context, state) {
        final Pool? pool = state.data;
        final List<int> ids = pool?.postIds ?? const [];
        final int index = max(ids.indexOf(post.id), 0);
        final int start = max(0, min(index - strip ~/ 2, ids.length - strip));
        final List<int> shown = ids.skip(start).take(strip).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => PoolLoadingPage(id)),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            pool == null ? '#$id' : poolName(pool),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15),
                          ),
                          if (pool != null)
                            Text(
                              poolPlaceWords(pool, post.id),
                              style: TextStyle(fontSize: 12, color: dim),
                            )
                          else
                            const LoadingWords(fontSize: 12),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: dim),
                  ],
                ),
              ),
            ),
            if (pool == null || shown.isNotEmpty)
              Skeletonizer(
                enabled: pool == null,
                child: Row(
                  spacing: 4,
                  children: [
                    for (int slot = 0; slot < strip; slot++)
                      Expanded(
                        child: pool == null
                            ? PostThumbnail(id: -1 - slot, height: 72)
                            : slot < shown.length
                            ? PostThumbnail(
                                id: shown[slot],
                                height: 72,
                                current: shown[slot] == post.id,
                              )
                            : const SizedBox(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
