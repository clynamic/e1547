import 'package:e1547/client/client.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/reply/reply.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/material.dart';

class TopicLoadingPage extends StatelessWidget {
  const TopicLoadingPage(this.id, {super.key, this.orderByOldest});

  final int id;
  final bool? orderByOldest;

  @override
  Widget build(BuildContext context) {
    final client = context.watch<Client>();
    final Query<Topic> query = client.topics.useGet(id: id);
    return QueryBuilder(
      query: query,
      builder: (context, state) => switch (state.data) {
        final Topic topic => TopicRepliesPage(
          topic: topic,
          orderByOldest: orderByOldest,
        ),
        null when state.isError => LargeTitleFailure(
          title: 'Topic #$id',
          error: state.error,
          onRetry: query.invalidate,
          notFound: 'There is no such topic',
        ),
        null => SkeletonPage(
          child: TopicRepliesPage(
            topic: const TopicGhost(),
            orderByOldest: orderByOldest,
          ),
        ),
      },
    );
  }
}
