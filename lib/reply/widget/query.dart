import 'package:e1547/client/client.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/reply/reply.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class ReplyPageQueryBuilder extends StatelessWidget {
  const ReplyPageQueryBuilder({super.key, required this.builder, this.query});

  final QueryMap? query;
  final PageQueryBuilderCallback<Reply, int> builder;

  @override
  Widget build(BuildContext context) {
    final client = context.watch<Client>();
    final query = client.replies.usePage(
      query:
          this.query ?? context.watch<ReplyParamsController>().value.toQuery(),
    );

    return PagedQueryBuilder(
      query: query,
      getItem: (id) => client.replies.useGet(id: id, vendored: true),
      builder: (context, state) => QueryFilter<Reply, int>(
        state: state,
        builder: (context, state) => builder(context, state, query),
      ),
    );
  }
}
