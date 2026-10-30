import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class PeopleBuilder extends StatelessWidget {
  const PeopleBuilder({super.key, required this.controller, this.me});

  final QueryFieldController controller;
  final String? me;

  bool _isPeople(String term) => metaKindOf(term) == MetaKind.people;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ({String key, String value})? current = controller.terms
        .where(_isPeople)
        .map(splitMeta)
        .firstOrNull;
    final PeopleRelation relation =
        PeopleRelation.byKey(current?.key ?? '') ?? PeopleRelation.favorited;
    final String? who = current?.value;
    final bool isMe = who != null && who == me;

    void write(PeopleRelation relation, String? who) => controller.replaceWhere(
      _isPeople,
      [if (who != null && who.isNotEmpty) '${relation.key}:$who'],
    );

    Future<void> someone() async {
      final String? name = await showDialog<String>(
        context: context,
        builder: (context) => TextInputDialog(
          title: 'Someone else',
          initial: isMe ? '' : who ?? '',
          label: 'Username',
        ),
      );
      if (name == null) return;
      write(relation, name.trim().replaceAll(' ', '_'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 6,
          children: [
            if (me != null)
              Expanded(
                child: MetaOption(
                  label: 'Me',
                  selected: isMe,
                  onTap: () => write(relation, isMe ? null : me),
                ),
              ),
            Expanded(
              flex: 2,
              child: MetaOption(
                label: who != null && !isMe
                    ? who.replaceAll('_', ' ')
                    : 'Someone else',
                selected: who != null && !isMe,
                onTap: someone,
              ),
            ),
          ],
        ),
        RadioGroup<PeopleRelation>(
          groupValue: relation,
          onChanged: (value) {
            if (value != null) write(value, who ?? me);
          },
          child: Column(
            children: [
              for (final PeopleRelation value in PeopleRelation.values)
                RadioListTile<PeopleRelation>(
                  value: value,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  title: Text(value.label),
                  secondary: Text(
                    '${value.key}:',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.45,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
