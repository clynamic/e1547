import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';

class UserNameField extends StatefulWidget {
  const UserNameField({
    super.key,
    required this.value,
    required this.hint,
    required this.onChanged,
  });

  final String? value;
  final String hint;
  final ValueChanged<String?> onChanged;

  @override
  State<UserNameField> createState() => _UserNameFieldState();
}

class _UserNameFieldState extends State<UserNameField> {
  final FocusNode focus = FocusNode();
  late String typed = widget.value ?? '';

  @override
  void initState() {
    super.initState();
    focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  void _pick(PartialUser user) {
    setState(() => typed = user.name);
    widget.onChanged(user.name);
    focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final Client client = context.watch<Client>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            FormTextField(
              value: widget.value,
              hint: widget.hint,
              icon: Icons.person_outline,
              focusNode: focus,
              selectOnFocus: true,
              onChanged: (value) {
                setState(() => typed = value ?? '');
                widget.onChanged(value);
              },
            ),
            if (widget.value case final String name when !focus.hasFocus)
              Positioned.fill(
                child: UserNameChip(name: name, onTap: focus.requestFocus),
              ),
          ],
        ),
        if (focus.hasFocus && userLookupReady(typed))
          Debounced<String>(
            value: typed.trim(),
            delay: userLookupPause,
            builder: (context, name) => QueryBuilder(
              query: client.users.useSearch(name: name),
              builder: (context, state) => LastValue<List<PartialUser>>(
                value: state.data,
                builder: (context, users) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final PartialUser user
                        in users ?? const <PartialUser>[])
                      MetaSuggestionRow(
                        typed: typed,
                        label: user.name,
                        padding: EdgeInsets.zero,
                        leading: UserAvatar(
                          id: user.avatarId,
                          userId: user.id,
                          hasCroppedAvatar: user.hasCroppedAvatar,
                          radius: suggestionAvatarSize / 2,
                          borderRadius: BorderRadius.circular(
                            AppStyle.of(context).smallRadius,
                          ),
                        ),
                        onTap: () => _pick(user),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class UserNameChip extends StatelessWidget {
  const UserNameChip({super.key, required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Client client = context.watch<Client>();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppStyle.of(context).well,
          borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Material(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(
                AppStyle.of(context).smallRadius,
              ),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(
                  AppStyle.of(context).smallRadius,
                ),
                child: SizedBox(
                  height: 32,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 10, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        QueryBuilder(
                          query: client.users.usePartialByName(name: name),
                          builder: (context, state) => switch (state.data) {
                            final PartialUser user => UserAvatar(
                              id: user.avatarId,
                              userId: user.id,
                              hasCroppedAvatar: user.hasCroppedAvatar,
                              radius: 12,
                            ),
                            null => const EmptyAvatar(radius: 12),
                          },
                        ),
                        Text(name, style: const TextStyle(fontSize: 15)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
