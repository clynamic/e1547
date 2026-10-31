import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class PostFamilySection extends StatelessWidget {
  const PostFamilySection({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final int? parentId = post.relationships.parentId;
    final List<int> children = (post.relationships.hasActiveChildren ?? true)
        ? post.relationships.children
        : const [];
    if (parentId == null && children.isEmpty) return const SizedBox.shrink();
    final List<(int, String, bool)> family = [
      if (parentId != null) (parentId, 'Parent', false),
      for (final int child in children) (child, 'Child', true),
    ];
    final Color dim = dimTextColor(context);
    return PostDetailSection(
      section: PostSection.family,
      label: 'Relations',
      summary: [
        if (parentId != null) 'Parent',
        if (children.isNotEmpty)
          '${children.length} ${children.length == 1 ? 'child' : 'children'}',
      ].join(' · '),
      child: ScrollEdgeFade(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              for (final (int id, String label, bool child) in family)
                SizedBox(
                  width: 88,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      PostThumbnail(
                        id: id,
                        height: 88,
                        onTap: child
                            ? () => pushPostGallery(
                                context,
                                params: PostParams(
                                  tags: 'parent:${post.id} order:id',
                                ),
                                initialPostId: id,
                              )
                            : null,
                      ),
                      Text(label, style: TextStyle(fontSize: 12, color: dim)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
