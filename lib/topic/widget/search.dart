import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/material.dart';

class TopicsPage extends StatelessWidget {
  const TopicsPage({super.key, this.query});

  final QueryMap? query;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => TopicParamsController(
      TopicParams.fromQuery(query).copyWith(sticky: false),
    ),
    child: PickerPage(
      label: 'Forum',
      body: (top) => SearchForum(top: top, dimmed: false),
    ),
  );
}
