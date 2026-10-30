import 'package:e1547/client/client.dart';
import 'package:e1547/pool/pool.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class PoolName extends StatelessWidget {
  const PoolName({super.key, required this.id, required this.builder});

  final int id;
  final Widget Function(BuildContext context, String name) builder;

  @override
  Widget build(BuildContext context) => QueryBuilder(
    query: context.watch<Client>().pools.useGet(id: id),
    builder: (context, state) => builder(context, switch (state.data) {
      final Pool pool => tagToName(pool.name),
      null => 'pool #$id',
    }),
  );
}
