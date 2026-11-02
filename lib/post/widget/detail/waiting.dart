import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

class PostLoadFailure extends StatelessWidget {
  const PostLoadFailure({
    super.key,
    required this.id,
    required this.error,
    required this.onRetry,
  });

  final int id;
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool missing = isNotFoundError(error);
    return NavBarCovered(
      child: ScrollToDismiss(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            fit: StackFit.expand,
            children: [
              DismissFade(
                child: ColoredBox(color: theme.scaffoldBackgroundColor),
              ),
              ListView(
                primary: true,
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top,
                ),
                children: [
                  SizedBox(
                    height:
                        MediaQuery.sizeOf(context).height *
                        postImageNoticeShare,
                    child: ColoredBox(
                      color: imageGroundColor(theme),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 10,
                        children: [
                          Icon(
                            missing ? Icons.search : Icons.warning,
                            size: 36,
                            color: missing
                                ? dimTextColor(context)
                                : Theme.of(context).colorScheme.error,
                          ),
                          Text(
                            missing
                                ? 'There is no post #$id'
                                : 'Post #$id did not load',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (missing)
                            Text(
                              'e621 has nothing under this number.',
                              style: TextStyle(
                                fontSize: 12,
                                color: dimTextColor(context),
                              ),
                            )
                          else
                            OutlinedButton(
                              onPressed: onRetry,
                              child: const Text('Retry'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
