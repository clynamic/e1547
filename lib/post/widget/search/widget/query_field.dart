import 'dart:math';

import 'package:e1547/pool/pool.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:e1547/wiki/wiki.dart';
import 'package:flutter/material.dart';

class QueryField extends StatelessWidget {
  const QueryField({
    super.key,
    required this.controller,
    this.previews = const {},
    this.focusNode,
    this.onSubmit,
    this.onChipTap,
    this.onMemberTap,
    this.color,
  });

  final QueryFieldController controller;
  final Map<String, TagPreview> previews;
  final FocusNode? focusNode;
  final VoidCallback? onSubmit;
  final ValueChanged<int>? onChipTap;
  final void Function(int index, int member)? onMemberTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([controller, ?focusNode]),
      builder: (context, child) {
        final bool focused = focusNode?.hasFocus ?? false;
        return Container(
          constraints: const BoxConstraints(minHeight: 44, maxHeight: 112),
          decoration: BoxDecoration(
            color: color ?? theme.cardColor,
            borderRadius: BorderRadius.circular(
              AppStyle.of(context).smallRadius,
            ),
            border: Border.all(
              color: focused
                  ? theme.colorScheme.primary.withValues(alpha: 0.6)
                  : theme.colorScheme.onSurface.withValues(alpha: 0.12),
            ),
          ),
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.all(6),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: focusNode?.requestFocus,
              child: LayoutBuilder(
                builder: (context, constraints) => Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (int index, String term)
                        in controller.terms.indexed)
                      if (groupMembers(term).isNotEmpty)
                        QueryGroupFrame(
                          term: term,
                          selected:
                              controller.selected == index &&
                              controller.selectedMember == null,
                          open: controller.open == index,
                          onTap: () => onChipTap != null
                              ? onChipTap!(index)
                              : controller.select(index),
                          chip: (member, name) => QueryChip(
                            term: name,
                            preview: previews[tagPreviewKey(name)],
                            selected:
                                controller.selected == index &&
                                controller.selectedMember == member,
                            onTap: () => onMemberTap != null
                                ? onMemberTap!(index, member)
                                : controller.selectMember(index, member),
                          ),
                        )
                      else
                        QueryChip(
                          term: term,
                          preview: previews[tagPreviewKey(term)],
                          selected: controller.selected == index,
                          onTap: () => onChipTap != null
                              ? onChipTap!(index)
                              : controller.select(index),
                        ),
                    if (controller.pending case final String prefix)
                      QueryGroupFrame(
                        term: '$prefix( )',
                        open: true,
                        chip: (member, name) => const SizedBox.shrink(),
                      ),
                    QueryFieldInput(
                      controller: controller,
                      focusNode: focusNode,
                      maxWidth: constraints.maxWidth,
                      onSubmit: onSubmit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class QueryFieldInput extends StatelessWidget {
  const QueryFieldInput({
    super.key,
    required this.controller,
    required this.maxWidth,
    this.focusNode,
    this.onSubmit,
  });

  final QueryFieldController controller;
  final double maxWidth;
  final FocusNode? focusNode;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle style = theme.textTheme.bodyLarge!.copyWith(fontSize: 15);
    final String hint = controller.terms.isEmpty ? 'Search tags' : '';
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: controller.typed.isEmpty ? hint : controller.typed,
        style: style,
      ),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final double textWidth = painter.width;
    painter.dispose();
    return SizedBox(
      width: min(maxWidth, max(64, textWidth + 24)),
      height: 28,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (controller.typed.isEmpty && hint.isNotEmpty)
            IgnorePointer(
              child: Text(
                hint,
                style: style.copyWith(
                  color: dimTextColor(context, lowTextOpacity),
                ),
              ),
            ),
          TextField(
            controller: controller.text,
            focusNode: focusNode,
            style: style,
            textInputAction: TextInputAction.search,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => onSubmit?.call(),
            decoration: null,
          ),
        ],
      ),
    );
  }
}

class QueryChip extends StatelessWidget {
  const QueryChip({
    super.key,
    required this.term,
    required this.selected,
    this.onTap,
    this.onLongPress,
    this.preview,
    this.category,
    this.dense = false,
    this.status,
  });

  final String term;
  final TagPreview? preview;
  final TagCategory? category;
  final TagStatus? status;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String prefix = termPrefix(term);
    final String name = term.substring(prefix.length);
    final bool meta = name.contains(':');
    final bool unknown = !meta && preview?.postCount == 0;
    final String? words = metaWords(name);
    final int? pool = poolIdOf(name);
    final IconData? icon = pool != null
        ? Icons.photo_library
        : words != null
        ? metaKindOf(name)?.icon
        : null;
    Widget label(String text) => Text.rich(
      TextSpan(
        children: [
          if (prefix.isNotEmpty)
            TextSpan(
              text: termPrefixLabel(prefix),
              style: TextStyle(color: termPrefixColor(prefix)),
            ),
          TextSpan(
            text: text,
            style: unknown
                ? TextStyle(
                    decoration: TextDecoration.underline,
                    decorationStyle: TextDecorationStyle.wavy,
                    decorationColor: theme.colorScheme.error,
                  )
                : null,
          ),
        ],
      ),
      maxLines: 1,
      style: dense ? const TextStyle(fontSize: 13) : null,
    );
    final Color stripe = tagMarkColor(
      theme,
      term,
      preview: preview,
      category: category,
    );
    return PressBuilder(
      onTap: onTap,
      onLongPress: onLongPress,
      onSecondaryTap: onLongPress,
      builder: (context, pressed) => DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primary.withValues(
                  alpha: pressed ? 0.24 : 0.16,
                )
              : theme.colorScheme.onSurface.withValues(
                  alpha: pressed ? 0.12 : 0.06,
                ),
          borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : status == TagStatus.blacklisted
                ? Theme.of(context).colorScheme.error.withValues(alpha: 0.55)
                : Colors.transparent,
          ),
        ),
        child: SizedBox(
          height: dense ? 26 : 28,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: status == null ? 3 : 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: stripe,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(AppStyle.of(context).smallRadius),
                  ),
                ),
                child: switch (status) {
                  final status? => Icon(
                    status.icon,
                    size: 16,
                    color: Colors.black.withValues(alpha: 0.78),
                  ),
                  null => null,
                },
              ),
              if (icon != null)
                Padding(
                  padding: const EdgeInsets.only(left: 5),
                  child: Icon(
                    icon,
                    size: dense ? 13 : 14,
                    color: dimTextColor(context),
                  ),
                ),
              Padding(
                padding: dense
                    ? const EdgeInsets.fromLTRB(6, 0, 7, 0)
                    : const EdgeInsets.symmetric(horizontal: 6),
                child: pool == null
                    ? label(words ?? name.replaceAll('_', ' '))
                    : PoolName(
                        id: pool,
                        builder: (context, name) => label(name),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class QueryGroupFrame extends StatelessWidget {
  const QueryGroupFrame({
    super.key,
    required this.term,
    required this.chip,
    this.onTap,
    this.selected = false,
    this.open = false,
  });

  final String term;
  final Widget Function(int member, String name) chip;
  final VoidCallback? onTap;
  final bool selected;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool excluded = groupExcluded(term);
    final Color edge = selected || open
        ? theme.colorScheme.primary
        : excluded
        ? Theme.of(context).colorScheme.error.withValues(alpha: 0.6)
        : AppStyle.of(context).outline;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: edge),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Wrap(
          spacing: 4,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 2, 4),
                child: Text.rich(
                  TextSpan(
                    children: [
                      if (groupPrefix(term) == '~')
                        TextSpan(
                          text: '~ ',
                          style: TextStyle(color: termPrefixColor('~')),
                        ),
                      TextSpan(text: groupLabel(term)),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.3,
                    color: excluded
                        ? Theme.of(context).colorScheme.error
                        : dimTextColor(context),
                  ),
                ),
              ),
            ),
            for (final (int member, String name) in groupMembers(term).indexed)
              chip(member, name),
          ],
        ),
      ),
    );
  }
}

class QueryChipActions extends StatelessWidget {
  const QueryChipActions({
    super.key,
    required this.term,
    required this.onChange,
    required this.onRemove,
    this.onGroup,
    this.onLeave,
  });

  final String term;
  final ValueChanged<String> onChange;
  final VoidCallback onRemove;
  final VoidCallback? onGroup;
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context) {
    final String name = tagWithoutPrefix(term);
    final bool excluded = term.startsWith('-');
    final List<String> members = groupMembers(term);
    if (members.isNotEmpty) {
      final bool none = groupExcluded(term);
      final bool or = groupPrefix(term) == '~';
      return Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            spacing: 6,
            children: [
              QueryChipAction(
                label: 'Exclude',
                icon: none ? Icons.check : Icons.remove,
                active: none,
                onTap: () => onChange(
                  groupOf(groupTerms(term), prefix: none ? '' : '-'),
                ),
              ),
              QueryChipAction(
                label: 'Or',
                icon: or ? Icons.check : Icons.alt_route,
                active: or,
                onTap: () =>
                    onChange(groupOf(groupTerms(term), prefix: or ? '' : '~')),
              ),
              QueryChipAction(
                label: 'Remove',
                icon: Icons.close,
                onTap: onRemove,
              ),
            ],
          ),
        ),
      );
    }
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 6,
          children: [
            QueryChipAction(
              label: 'Exclude',
              icon: excluded ? Icons.check : Icons.remove,
              active: excluded,
              onTap: () => onChange(excluded ? name : '-$name'),
            ),
            if (onLeave case final onLeave?)
              QueryChipAction(
                label: 'Leave group',
                icon: Icons.logout,
                onTap: onLeave,
              )
            else if (onGroup case final onGroup?)
              QueryChipAction(
                label: 'Any of',
                icon: Icons.keyboard_double_arrow_up,
                onTap: onGroup,
              ),
            if (!name.contains(':'))
              QueryChipAction(
                label: 'Wiki',
                icon: Icons.info_outline,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => WikiLoadingPage.title(name),
                  ),
                ),
              ),
            QueryChipAction(
              label: 'Remove',
              icon: Icons.close,
              onTap: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

class QueryChipAction extends StatelessWidget {
  const QueryChipAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final Color color = dimTextColor(context, highTextOpacity);
    return Expanded(
      child: Material(
        color: active
            ? color.withValues(alpha: 0.16)
            : AppStyle.of(context).well,
        borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppStyle.of(context).smallRadius),
          child: SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                Icon(icon, color: color, size: 20),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
