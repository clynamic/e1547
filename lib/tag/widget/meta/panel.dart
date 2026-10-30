import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class MetaPanel extends StatelessWidget {
  const MetaPanel({
    super.key,
    required this.controller,
    required this.kind,
    required this.onPick,
    required this.onBack,
    this.me,
    this.pools,
  });

  final QueryFieldController controller;
  final MetaKind? kind;
  final ValueChanged<MetaKind> onPick;
  final VoidCallback onBack;
  final String? me;
  final Widget? pools;

  @override
  Widget build(BuildContext context) {
    final MetaKind? kind = this.kind;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) {
        final String raw = kind == null
            ? ''
            : controller.terms.where((e) => metaKindOf(e) == kind).join(' ');
        return SheetPanel(
          title: kind?.label ?? 'Add a filter',
          icon: kind == null ? Icons.keyboard : Icons.arrow_back,
          tooltip: kind == null ? 'Close' : 'All filters',
          onClose: onBack,
          trailing: Text(
            raw,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 11,
              color: dimTextColor(context),
            ),
          ),
          child: switch (kind) {
            null => MetaCatalog(onPick: onPick),
            MetaKind.date => DateBuilder(controller: controller),
            MetaKind.counts => CountsBuilder(controller: controller),
            MetaKind.order => OrderBuilder(controller: controller),
            MetaKind.rating => RatingBuilder(controller: controller),
            MetaKind.file => FileBuilder(controller: controller),
            MetaKind.size => SizeBuilder(controller: controller),
            MetaKind.people => PeopleBuilder(controller: controller, me: me),
            MetaKind.properties => PropertiesBuilder(
              controller: controller,
              properties: PostProperty.values,
              status: true,
            ),
            MetaKind.family => PropertiesBuilder(
              controller: controller,
              properties: const [
                PostProperty.hasParent,
                PostProperty.hasChildren,
              ],
            ),
            MetaKind.text => PropertiesBuilder(
              controller: controller,
              properties: const [
                PostProperty.hasSource,
                PostProperty.hasDescription,
              ],
            ),
            MetaKind.status => StatusBuilder(controller: controller),
            MetaKind.pools => pools ?? const SizedBox.shrink(),
          },
        );
      },
    );
  }
}

class MetaCatalog extends StatelessWidget {
  const MetaCatalog({super.key, required this.onPick});

  final ValueChanged<MetaKind> onPick;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      childAspectRatio: 2,
      children: [
        for (final MetaKind kind in MetaKind.values)
          Material(
            color: wellColor(theme),
            borderRadius: BorderRadius.circular(
              AppStyle.of(context).smallRadius,
            ),
            child: InkWell(
              onTap: () => onPick(kind),
              borderRadius: BorderRadius.circular(
                AppStyle.of(context).smallRadius,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 3,
                children: [
                  Icon(kind.icon, size: 20),
                  Text(kind.label, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
