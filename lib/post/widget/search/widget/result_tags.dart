import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class ResultTags extends StatelessWidget {
  const ResultTags({
    super.key,
    required this.posts,
    required this.onAdd,
    required this.onExclude,
    this.limit = 15,
  });

  final List<Post> posts;
  final ValueSetter<String> onAdd;
  final ValueSetter<String> onExclude;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<CountedTag> tags = countTagsByPosts(posts)
      ..sort((a, b) => b.count.compareTo(a.count));
    if (tags.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            'Tap a tag to add it. Hold it to exclude it.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: dimTextColor(context),
            ),
          ),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final CountedTag tag in tags.take(limit))
                ResultTag(
                  tag: tag,
                  onTap: () => onAdd(tag.tag),
                  onLongPress: () => onExclude(tag.tag),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class ResultTag extends StatelessWidget {
  const ResultTag({
    super.key,
    required this.tag,
    required this.onTap,
    required this.onLongPress,
  });

  final CountedTag tag;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          height: 32,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 3,
                color: TagCategory.byName(
                  tag.category,
                )?.colorFor(Theme.of(context).brightness),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(7, 0, 6, 0),
                child: Text(tagToTitle(tag.tag)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.08,
                      ),
                    ),
                  ),
                ),
                child: Text(
                  '${tag.count}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: dimTextColor(context),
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
