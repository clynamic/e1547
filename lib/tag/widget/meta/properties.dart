import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class PropertiesBuilder extends StatelessWidget {
  const PropertiesBuilder({
    super.key,
    required this.controller,
    required this.properties,
    this.status = false,
  });

  final QueryFieldController controller;
  final List<PostProperty> properties;
  final bool status;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      for (final PostProperty property in properties)
        Row(
          children: [
            Expanded(child: Text(property.label)),
            SizedBox(
              width: 150,
              child: Segments<bool?>(
                values: const [null, true, false],
                label: (e) => switch (e) {
                  null => 'Any',
                  true => 'Yes',
                  false => 'No',
                },
                selected: switch (metaValue(controller, property.key)) {
                  'true' => true,
                  'false' => false,
                  _ => null,
                },
                onPick: (value) => controller.replaceWhere(
                  (e) => isMetaKey(e, {property.key}),
                  [if (value != null) '${property.key}:$value'],
                ),
              ),
            ),
          ],
        ),
      if (status) ...[
        const SizedBox(height: 8),
        StatusBuilder(controller: controller),
      ],
    ],
  );
}

class StatusBuilder extends StatelessWidget {
  const StatusBuilder({super.key, required this.controller});

  final QueryFieldController controller;

  @override
  Widget build(BuildContext context) {
    final String? value = metaValue(controller, 'status');
    final PostStatus selected = value == null
        ? PostStatus.active
        : PostStatus.byValue(value) ?? PostStatus.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        const MetaLabel('Status'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final PostStatus status in PostStatus.values)
              MetaOption(
                label: status.label,
                selected: status == selected,
                onTap: () => controller.replaceWhere(
                  (e) => isMetaKey(e, {'status'}),
                  [if (status.value != null) 'status:${status.value}'],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
