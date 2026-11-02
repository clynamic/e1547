import 'package:e1547/client/client.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';

class UserLoadingPage extends StatelessWidget {
  const UserLoadingPage(int this.id, {super.key}) : name = null;

  const UserLoadingPage.name(String this.name, {super.key}) : id = null;

  final int? id;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final users = context.watch<Client>().users;
    final id = this.id;
    final Query<User> query = id != null
        ? users.useGet(id: id)
        : users.useGetByName(name: name!);
    return QueryBuilder(
      query: query,
      builder: (context, state) => switch (state.data) {
        final User user => UserPage(user: user),
        null when state.isError => LargeTitleFailure(
          title: name ?? 'User #$id',
          error: state.error,
          onRetry: query.invalidate,
          notFound: 'There is no such user',
        ),
        null => SkeletonPage(
          child: UserPage(
            user: const UserGhost(),
            summary: id == null ? null : users.partialUserCache.get(id),
          ),
        ),
      },
    );
  }
}
