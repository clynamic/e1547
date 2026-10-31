import 'package:e1547/shared/shared.dart';
import 'package:e1547/tag/tag.dart';
import 'package:flutter/material.dart';

class OrderBuilder extends StatelessWidget {
  const OrderBuilder({super.key, required this.controller});

  final QueryFieldController controller;

  @override
  Widget build(BuildContext context) {
    final String? value = metaValue(controller, 'order');
    final ({MetaOrder order, bool lowest}) parsed =
        (value != null ? MetaOrder.parse(value) : null) ??
        (order: MetaOrder.newest, lowest: false);
    final MetaOrder order = parsed.order;
    final bool lowest = parsed.lowest;

    void write(MetaOrder order, {required bool lowest}) =>
        controller.replaceWhere((e) => isMetaKey(e, {'order'}), [
          ?order.term(lowest: lowest),
        ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 4.2,
          children: [
            for (final MetaOrder value in MetaOrder.values)
              MetaOption(
                label: value.label,
                selected: value == order,
                onTap: () => write(value, lowest: lowest),
              ),
          ],
        ),
        if (order.directed)
          Segments<bool>(
            values: const [false, true],
            label: (e) => e ? 'Lowest first' : 'Highest first',
            selected: lowest,
            onPick: (value) => write(order, lowest: value),
          ),
      ],
    );
  }
}
