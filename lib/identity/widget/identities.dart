import 'package:e1547/app/app.dart';
import 'package:e1547/identity/identity.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sub/flutter_sub.dart';

class IdentitiesPage extends StatelessWidget {
  const IdentitiesPage({super.key});

  Widget tile(BuildContext context, Identity identity) {
    bool selected = context.watch<IdentityClient>().identity == identity;
    return Row(
      children: [
        Container(
          height: 8,
          width: 8,
          decoration: BoxDecoration(
            color: selected ? Theme.of(context).colorScheme.primary : null,
            shape: BoxShape.circle,
          ),
        ),
        Expanded(
          child: ListTile(
            leading: IdentityAvatar(identity.id),
            title: Text(identity.usernameOrAnon),
            onTap: () {
              context.read<IdentityClient>().activate(identity.id);
              Navigator.of(context).maybePop();
            },
            trailing: PopupMenuButton<VoidCallback>(
              icon: const Dimmed(child: Icon(Icons.more_vert)),
              onSelected: (value) => value(),
              itemBuilder: (context) => [
                PopupMenuTile(
                  title: 'Edit',
                  icon: Icons.edit,
                  value: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => IdentityPage(identity: identity),
                    ),
                  ),
                ),
                PopupMenuTile(
                  title: 'Remove',
                  icon: Icons.delete,
                  value: () => showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Remove account?'),
                      content: const Text(
                        'All its data will be permanently removed, including history and follows.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: Navigator.of(context).maybePop,
                          child: const Text('CANCEL'),
                        ),
                        ElevatedButton(
                          child: const Text('REMOVE'),
                          onPressed: () {
                            Navigator.of(context).maybePop();
                            final storage = context.read<AppStorage>();
                            context.read<IdentityClient>().remove(identity);
                            removeIdentityQueries(
                              cache: storage.queryCache,
                              database: storage.sqlite,
                              identity: identity.id,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget form(BuildContext context, List<Identity> identities) {
    Map<String, List<Identity>> groups = {};
    for (final identity in identities) {
      groups.putIfAbsent(identity.host, () => []).add(identity);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(
            'Accounts',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        for (final MapEntry(key: host, value: group) in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
            child: Text(
              linkToDisplay(host),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          for (final identity in group) tile(context, identity),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SubStream(
      create: () => context.watch<IdentityClient>().all().stream,
      builder: (context, snapshot) => LimitedWidthLayout.builder(
        builder: (context) {
          List<Identity>? identities = snapshot.data;
          return Scaffold(
            appBar: const TransparentAppBar(
              child: DefaultAppBar(leading: CloseButton()),
            ),
            floatingActionButtonLocation: Handedness.of(
              context,
            ).floatingActionButtonLocation,
            floatingActionButton: identities != null
                ? NavBarFollow(
                    child: FloatingActionButton(
                      child: const Icon(Icons.add),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const IdentityPage(),
                        ),
                      ),
                    ),
                  )
                : null,
            body: LimitedWidthLayout.builder(
              maxWidth: 520,
              builder: (context) => Center(
                child: ListView(
                  padding: LimitedWidthLayout.of(
                    context,
                  ).padding.add(defaultActionListPadding),
                  shrinkWrap: true,
                  children: [
                    if (identities == null)
                      const Center(child: HexagonalLoadingIndicator())
                    else if (snapshot.hasError)
                      const IconMessage(
                        icon: Icon(Icons.warning_amber),
                        title: Text('Failed to load identities'),
                      )
                    else
                      form(context, identities),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
