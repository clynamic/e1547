import 'package:e1547/client/client.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/reply/reply.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/material.dart';

class ReplyLoadingPage extends StatelessWidget {
  const ReplyLoadingPage(this.id, {super.key, this.orderByOldest});

  final int id;
  final bool? orderByOldest;

  @override
  Widget build(BuildContext context) {
    final client = context.watch<Client>();
    final Query<Reply> query = client.replies.useGet(id: id);
    return QueryBuilder(
      query: query,
      builder: (context, state) => switch (state.data) {
        final Reply reply => TopicLoadingPage(
          reply.topicId,
          orderByOldest: orderByOldest,
        ),
        null when state.isError => LargeTitleFailure(
          title: 'Forum post #$id',
          error: state.error,
          onRetry: query.invalidate,
          notFound: 'There is no such forum post',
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
