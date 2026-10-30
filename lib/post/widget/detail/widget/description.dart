import 'package:e1547/markup/markup.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class PostDescription extends StatelessWidget {
  const PostDescription({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: TextStyle(
      fontSize: 15,
      color: dimTextColor(context, highTextOpacity),
    ),
    child: DTextFold(text: post.description),
  );
}
