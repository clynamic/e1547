import 'package:e1547/client/client.dart';
import 'package:e1547/comment/comment.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/reply/reply.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/material.dart';

String replyOrderName(ReplyOrder order) => switch (order) {
  ReplyOrder.oldest => 'Oldest first',
  ReplyOrder.newest => 'Newest first',
};

String topicSubtitle(Topic topic) => [
  ?TopicCategory.byId(topic.categoryId)?.label,
  countWords(topicReplies(topic), 'reply', 'replies'),
].join(' · ');

bool replyOpens({
  required ReplyOrder order,
  required int index,
  required int count,
  required bool hasMore,
}) => switch (order) {
  ReplyOrder.oldest => index == 0,
  ReplyOrder.newest => !hasMore && index == count - 1,
};

class TopicRepliesPage extends StatelessWidget {
  const TopicRepliesPage({super.key, required this.topic, this.orderByOldest});

  final Topic topic;
  final bool? orderByOldest;

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return FilterControllerProvider(
      create: (_) => ReplyFilter(client),
      keys: (_) => [client],
      child: ChangeNotifierProvider(
        create: (_) => ReplyParamsController(
          ReplyParams(
            topicId: topic.id,
            order: (orderByOldest ?? true)
                ? ReplyOrder.oldest
                : ReplyOrder.newest,
          ),
        ),
        builder: (context, _) => MultiProvider(
          providers: [
            ChangeNotifierProvider<RefreshNoteController>(
              create: (_) => RefreshNoteController(),
            ),
            ChangeNotifierProvider<OrderPicking>(create: (_) => OrderPicking()),
          ],
          builder: (context, _) {
            final ReplyParamsController params = context
                .watch<ReplyParamsController>();
            final ReplyOrder order = params.value.order;
            final OrderPicking picking = context.watch<OrderPicking>();
            return TopicHistoryConnector(
              topic: topic,
              child: Scaffold(
                body: GestureDetector(
                  onTap: picking.value ? () => picking.value = false : null,
                  child: ReplyPageQueryBuilder(
                    builder: (context, state, query) => NavBarDock(
                      builder: topic.locked
                          ? (_) => const TopicLockedNote()
                          : null,
                      child: LargeTitleScrollView(
                        onRefresh: () => refreshComments(
                          query,
                          context.read<RefreshNoteController>(),
                        ),
                        title: topic.title,
                        subtitle: Text(topicSubtitle(topic)),
                        actions: [
                          TitleOrderAction(
                            label: replyOrderName(order),
                            picking: picking,
                          ),
                          if (client.hasLogin && !topic.locked)
                            TitleAction(
                              label: 'Reply',
                              onPressed: () => writeReply(
                                context: context,
                                topicId: topic.id,
                              ),
                            ),
                        ],
                        slivers: [
                          SliverOrderSegments<ReplyOrder>(
                            open: picking.value,
                            values: const [
                              ReplyOrder.oldest,
                              ReplyOrder.newest,
                            ],
                            label: replyOrderName,
                            order: order,
                            onPick: (value) {
                              picking.value = false;
                              params.update((p) => p.copyWith(order: value));
                            },
                          ),
                          SliverDim(
                            dimmed: picking.value,
                            sliver: SliverBottomInsetPadding(
                              sliver: SliverSkeletonPaging<Reply>(
                                state: state.paging,
                                fetchNextPage: query.getNextPage,
                                ghost: ReplyGhost.new,
                                builder: (context, paging, fetchNextPage) =>
                                    PagedSliverList<int, Reply>(
                                      state: paging,
                                      fetchNextPage: fetchNextPage,
                                      builderDelegate:
                                          defaultPagedChildBuilderDelegate(
                                            onRetry: query.getNextPage,
                                            itemBuilder:
                                                (context, reply, index) =>
                                                    ReplyRow(
                                                      reply: reply,
                                                      opening: replyOpens(
                                                        order: order,
                                                        index: index,
                                                        count:
                                                            state
                                                                .paging
                                                                .items
                                                                ?.length ??
                                                            0,
                                                        hasMore: state
                                                            .paging
                                                            .hasNextPage,
                                                      ),
                                                    ),
                                            onEmpty: const Text('No replies'),
                                            onError: const Text(
                                              'Failed to load replies',
                                            ),
                                          ),
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class TopicLockedNote extends StatelessWidget {
  const TopicLockedNote({super.key});

  @override
  Widget build(BuildContext context) {
    final Color dim = dimTextColor(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        spacing: 10,
        children: [
          Icon(Icons.lock, size: 18, color: dim),
          Expanded(
            child: Text(
              'Locked · replies are closed',
              style: TextStyle(fontSize: 14, color: dim),
            ),
          ),
        ],
      ),
    );
  }
}
