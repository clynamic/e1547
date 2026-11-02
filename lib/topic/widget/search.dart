import 'package:e1547/shared/shared.dart';
import 'package:e1547/topic/topic.dart';
import 'package:flutter/material.dart';

class TopicsPage extends StatelessWidget {
  const TopicsPage({super.key, this.search});

  final ForumSearch? search;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => ForumSearchController(search),
    child: PickerPage(
      label: 'Forum',
      body: (top) => SearchForum(top: top, dimmed: false),
    ),
  );
}
