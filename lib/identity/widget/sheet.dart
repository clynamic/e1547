import 'package:e1547/identity/identity.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sub/flutter_sub.dart';

Future<void> showAccountsSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: wellColor(Theme.of(context)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppStyle.of(context).largeRadius),
        ),
      ),
      builder: (context) => const AccountsSheet(),
    );

class SwitchAccountButton extends StatelessWidget {
  const SwitchAccountButton({super.key, this.always = true});

  final bool always;

  @override
  Widget build(BuildContext context) {
    final Widget button = IconButton(
      tooltip: 'Switch account',
      icon: const Icon(Icons.swap_horiz),
      onPressed: () => showAccountsSheet(context),
    );
    if (always) return button;
    final IdentityClient client = context.watch<IdentityClient>();
    return SubStream<List<Identity>>(
      create: () => client.all().stream,
      keys: [client],
      builder: (context, snapshot) =>
          (snapshot.data?.length ?? 0) > 1 ? button : const SizedBox.shrink(),
    );
  }
}

class AccountsSheet extends StatelessWidget {
  const AccountsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final IdentityClient client = context.watch<IdentityClient>();
    return SubStream<List<Identity>>(
      create: () => client.all().stream,
      keys: [client],
      builder: (context, snapshot) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetGrip(padding: EdgeInsets.only(top: 4, bottom: 12)),
              for (final Identity identity in snapshot.data ?? const [])
                AccountRow(
                  identity: identity,
                  current: identity.id == client.identity.id,
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppStyle.of(context).line),
                  ),
                ),
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const IdentityPage(),
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        spacing: 14,
                        children: [
                          Icon(Icons.add),
                          Text(
                            'Add an account',
                            style: TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AccountRow extends StatelessWidget {
  const AccountRow({super.key, required this.identity, required this.current});

  final Identity identity;
  final bool current;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () {
      context.read<IdentityClient>().activate(identity.id);
      Navigator.of(context).maybePop();
    },
    onLongPress: () => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: wellColor(Theme.of(context)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppStyle.of(context).largeRadius),
        ),
      ),
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetGrip(padding: EdgeInsets.all(12)),
            SheetAction(
              icon: Icons.edit,
              title: 'Edit',
              onTap: () {
                Navigator.of(sheet).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => IdentityPage(identity: identity),
                  ),
                );
              },
            ),
            SheetAction(
              icon: Icons.delete,
              title: 'Remove',
              color: Theme.of(context).colorScheme.error,
              onTap: () {
                Navigator.of(sheet).pop();
                confirmRemoveIdentity(context, identity);
              },
            ),
          ],
        ),
      ),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 14,
          children: [
            IdentityAvatar(identity.id),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    identity.usernameOrAnon,
                    style: const TextStyle(fontSize: 16),
                  ),
                  Text(
                    linkToDisplay(identity.host),
                    style: TextStyle(
                      fontSize: 13,
                      color: dimTextColor(context),
                    ),
                  ),
                ],
              ),
            ),
            if (current)
              Icon(Icons.check, color: Theme.of(context).colorScheme.primary),
          ],
        ),
      ),
    ),
  );
}
