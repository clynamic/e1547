import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const double fullscreenBarHeight = 64;

class PostFullscreenAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const PostFullscreenAppBar({super.key, required this.post});

  final Post post;

  @override
  Size get preferredSize => const Size.fromHeight(fullscreenBarHeight);

  @override
  Widget build(BuildContext context) => DismissFade(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.55),
            Colors.black.withValues(alpha: 0),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: fullscreenBarHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: IconTheme.merge(
              data: IconThemeData(
                color: Colors.white.withValues(alpha: highTextOpacity),
              ),
              child: Row(
                children: [
                  const BackButton(),
                  const Spacer(),
                  PopupMenuButton<VoidCallback>(
                    tooltip: 'More',
                    position: PopupMenuPosition.over,
                    useRootNavigator: true,
                    icon: const Icon(Icons.more_vert),
                    onSelected: (value) => value(),
                    itemBuilder: (context) =>
                        postMenuPostActions(context, post),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
